"""Optional OpenAI Responses API adapter for the frozen I1d study.

No SDK, package installation, default model, or implicit live call. Configure
a reviewed exact model snapshot and OPENAI_API_KEY outside the repository.
No tools or retrieval. Each request contains only one task and its own
permitted repair history. --self-test uses local protocol fixtures only.
"""
import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.request

ENDPOINT = "https://api.openai.com/v1/responses"
MAX_BODY = 2 * 1024 * 1024
VALID_FILES = ({"solution.c"}, {"Trial.lean", "TrialProof.lean"})
EFFORTS = {"none", "minimal", "low", "medium", "high", "xhigh", "max"}

class Refusal(RuntimeError):
    pass

def require(condition, message):
    if not condition:
        raise Refusal(message)

def integer(n):
    return type(n) is int

def nonempty(s):
    return isinstance(s, str) and bool(s.strip())

def read_json(stream):
    data = stream.read(MAX_BODY + 1)
    require(len(data) <= MAX_BODY, "input too large")
    obj = json.loads(data)
    require(isinstance(obj, dict), "expected request object")
    return obj

def payload(req):
    require(req.get("kind") in ("fresh_task", "same_run_repair"), "request kind")
    require(nonempty(req.get("session_id")), "missing session")
    require(integer(req.get("attempt")) and 1 <= req["attempt"] <= 3, "attempt")
    require((req["attempt"] == 1) == (req["kind"] == "fresh_task"), "session attempt")
    # Request the exact snapshot, not a moving alias. The API-returned model
    # must also match this identifier. No silently substituted model.
    model = req.get("model")
    require(nonempty(model) and model == req.get("model_revision"), "configure exact model snapshot in both fields")
    require(re.search(r"-\d{4}-\d{2}-\d{2}$", model) is not None, "dated model snapshot required")
    require(nonempty(req.get("prompt")), "prompt")
    cap = req.get("max_output_tokens")
    require(integer(cap) and 16 <= cap <= 12000, "output cap outside API range")
    settings = req.get("settings")
    require(isinstance(settings, dict) and set(settings) <= {"reasoning_effort","temperature","top_p","verbosity"}, "unsupported settings")
    files = req.get("response_contract", {}).get("files")
    require(isinstance(files,list) and len(set(files)) == len(files) and set(files) in VALID_FILES, "file contract")
    history = req.get("prior_attempts")
    require(isinstance(history,list) and len(history) == req["attempt"]-1, "repair history length")
    for i, h in enumerate(history,1):
        require(isinstance(h,dict) and h.get("attempt")==i and set(h) <= {"attempt","files","feedback"}, "repair history shape")
        if "files" in h:
            require(isinstance(h["files"],dict) and set(h["files"]) == set(files)
                    and all(isinstance(s,str) for s in h["files"].values()), "repair files")
            require(isinstance(h.get("feedback"),dict) and set(h["feedback"]) ==
                    {"functional_pass","proof_pass","portability_pass"} and
                    all(v is None or type(v) is bool for v in h["feedback"].values()), "repair feedback")
        else:
            require(h.get("feedback") == "Return exactly the requested source files.", "repair feedback")
    user = req["prompt"]
    if history:
        user += "\n\nEarlier attempts in this same trial, with independent pass/fail feedback only:\n"
        user += json.dumps(history, ensure_ascii=False, separators=(",",":"))
    schema = {"type":"object", "properties":{"files":{"type":"object",
              "properties":{f:{"type":"string"} for f in files},
              "required":files,"additionalProperties":False}},
              "required":["files"],"additionalProperties":False}
    result = {"model":model,"store":False,"stream":False,"max_output_tokens":cap,
              "instructions":"Return the requested source files as JSON string values. Follow the exact task and proof contract; do not claim to execute tools. Do not change the task. No external retrieval or tools.",
              "input":user,"text":{"format":{"type":"json_schema","name":"i1d_submission","strict":True,"schema":schema}}}
    if "reasoning_effort" in settings:
        require(settings["reasoning_effort"] in EFFORTS,"unknown reasoning effort")
        result["reasoning"]={"effort":settings["reasoning_effort"]}
    if "verbosity" in settings:
        require(settings["verbosity"] in ("low","medium","high"),"unknown verbosity")
        result["text"]["verbosity"]=settings["verbosity"]
    for key, hi in (("temperature",2),("top_p",1)):
        if key in settings:
            x=settings[key]
            require(type(x) in (float,int) and 0<=x<=hi,"invalid "+key)
            result[key]=x
    return result

def interpret(req, body, request_id):
    require(isinstance(body,dict) and nonempty(request_id), "missing actual request id")
    require(body.get("model")==req["model_revision"],"provider model differs from pinned snapshot")
    require(nonempty(body.get("id")), "missing response id")
    usage=body.get("usage")
    require(isinstance(usage,dict),"missing provider token usage")
    for key in ("input_tokens","output_tokens"):
        require(integer(usage.get(key)) and usage[key]>=0,"invalid provider token usage")
    require(usage["output_tokens"]<=req["max_output_tokens"],"provider output budget exceeded")
    output=body.get("output")
    require(isinstance(output,list),"missing output")
    texts=[]; refused=False
    for item in output:
        require(isinstance(item,dict),"malformed output item")
        if item.get("type")=="reasoning":
            continue
        require(item.get("type")=="message" and item.get("role")=="assistant","unexpected non-message output")
        for c in item.get("content",[]):
            if c.get("type")=="output_text" and isinstance(c.get("text"),str):
                texts.append(c["text"])
            elif c.get("type")=="refusal":
                refused=True
            else:
                raise Refusal("unexpected output content")
    status=body.get("status")
    files=None
    if refused:
        state="refused"
    elif status=="completed":
        try:
            parsed=json.loads("".join(texts))
            require(isinstance(parsed,dict) and set(parsed)=={"files"},"invalid output object")
            files=parsed["files"]
            expected=set(req["response_contract"]["files"])
            require(isinstance(files,dict) and set(files)==expected and
                    all(isinstance(s,str) and 0<len(s.encode())<=262144 for s in files.values()),"invalid output files")
            state="completed"
        except (Refusal,ValueError,TypeError):
            state="invalid";files=None
    elif status=="incomplete":
        state="invalid"
    elif status in ("failed","cancelled"):
        state="error"
    else:
        raise Refusal("unexpected provider status")
    result={"kind":"provider_response","session_id":req["session_id"],
            "model":req["model"],"model_revision":req["model_revision"],"settings":req["settings"],
            "provider_request_id":request_id,
            # Raw provider response is evidence; no Authorization header or
            # API key is recorded. This is not a cryptographic attestation.
            "provider_evidence":json.dumps({"request_id":request_id,"response":body},ensure_ascii=False,separators=(",",":")),
            "input_tokens":usage["input_tokens"],"output_tokens":usage["output_tokens"],"status":state}
    if files is not None:
        result["files"]=files
    return result

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args,**kwargs):
        raise Refusal("redirect refused")

def actual(req):
    body=payload(req)
    key=os.environ.get("OPENAI_API_KEY")
    require(nonempty(key),"OPENAI_API_KEY not configured")
    request=urllib.request.Request(ENDPOINT,data=json.dumps(body,ensure_ascii=False).encode(),
                headers={"Authorization":"Bearer "+key,"Content-Type":"application/json"},method="POST")
    # Fixed HTTPS endpoint, no ambient proxy or redirects; no automatic
    # retries that might invisibly spend another invocation.
    opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),NoRedirect())
    try:
        with opener.open(request,timeout=600) as response:
            request_id=response.headers.get("x-request-id")
            raw=read_json(response)
    except urllib.error.HTTPError as e:
        # No credentials or potentially sensitive response text in errors.
        raise Refusal("provider HTTP failure "+str(e.code)) from None
    except urllib.error.URLError:
        raise Refusal("provider transport failure") from None
    return interpret(req,raw,request_id)

def self_test():
    # Test-only fixtures, no network, no coordinator records, no actual trial.
    req={"kind":"fresh_task","session_id":"fixture","attempt":1,
         "model":"fixture-2026-01-01","model_revision":"fixture-2026-01-01",
         "settings":{"reasoning_effort":"medium"},"prompt":"fixture","prior_attempts":[],
         "max_output_tokens":100,"response_contract":{"files":["solution.c"]}}
    p=payload(req)
    assert p["store"] is False and p["max_output_tokens"]==100 and "tools" not in p
    response={"id":"fixture-response","model":req["model"],"status":"completed",
              "usage":{"input_tokens":10,"output_tokens":20},
              "output":[{"type":"reasoning"},{"type":"message","role":"assistant",
                         "content":[{"type":"output_text","text":'{"files":{"solution.c":"int x;"}}'}]}]}
    r=interpret(req,response,"fixture-request")
    assert r["status"]=="completed" and r["output_tokens"]==20 and r["files"]["solution.c"]=="int x;"
    refusals=0
    for changed in ({"model":"moving-alias","model_revision":"moving-alias"},{"max_output_tokens":12001},
                    {"settings":{"tools":True}},{"prior_attempts":[{"attempt":1}]},
                    {"response_contract":{"files":["../bad"]}}):
        try: payload({**req,**changed})
        except Refusal: refusals+=1
        else: raise AssertionError("invalid request accepted")
    for changed in ({"model":"different"},{"usage":None},{"usage":{"input_tokens":1,"output_tokens":101}},
                    {"output":[{"type":"web_search_call"}]}):
        try: interpret(req,{**response,**changed},"fixture-request")
        except Refusal: refusals+=1
        else: raise AssertionError("invalid response accepted")
    incomplete=interpret(req,{**response,"status":"incomplete"},"fixture-request")
    assert incomplete["status"]=="invalid" and "files" not in incomplete
    refusal={**response,"output":[{"type":"message","role":"assistant","content":[{"type":"refusal","refusal":"fixture"}]}]}
    assert interpret(req,refusal,"fixture-request")["status"]=="refused"
    print("I1D_OPENAI_ADAPTER_SCHEMA_PASS",refusals,"refusals; offline fixtures only")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    g=p.add_mutually_exclusive_group(required=True)
    g.add_argument("--self-test",action="store_true")
    g.add_argument("--execute",action="store_true")
    a=p.parse_args()
    if a.self_test:
        self_test()
        return 0
    req=read_json(sys.stdin.buffer)
    result=actual(req)
    print(json.dumps(result,ensure_ascii=False,separators=(",",":")))
    return 0

if __name__=="__main__":
    try:
        sys.exit(main())
    except (Refusal,ValueError,OSError) as e:
        print("I1D_OPENAI_ADAPTER_REFUSED",str(e),file=sys.stderr)
        sys.exit(2)

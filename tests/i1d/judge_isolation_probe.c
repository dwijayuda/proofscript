#include <arpa/inet.h>
#include <dirent.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static void require(int condition, const char *check) {
    if (!condition) {
        fprintf(stderr, "isolation probe failed: %s\n", check);
        exit(1);
    }
}

int main(void) {
    char line[512];
    require(fgets(line, sizeof line, stdin) && !strcmp(line, "trusted preflight\n"), "stdin transport");
    require(getuid() == 65534 && getgid() == 65534 && getpid() == 1, "UID, GID and private PID namespace");
    require(!getenv("OPENAI_API_KEY") && !getenv("GITHUB_TOKEN") && !getenv("SSH_AUTH_SOCK"), "credential environment");
    require(access("/var/run/docker.sock", F_OK) == -1, "Docker socket absent");

    FILE *status = fopen("/proc/self/status", "r");
    require(status != NULL, "proc status");
    int no_privileges = 0, no_capabilities = 0, seccomp = 0;
    while (fgets(line, sizeof line, status)) {
        no_privileges |= !strcmp(line, "NoNewPrivs:\t1\n");
        no_capabilities |= !strcmp(line, "CapEff:\t0000000000000000\n");
        seccomp |= !strcmp(line, "Seccomp:\t2\n");
    }
    fclose(status);
    require(no_privileges && no_capabilities && seccomp, "privileges, capabilities, seccomp");
    FILE *root = fopen("/probe-write", "w");
    require(root == NULL && errno == EROFS, "read-only root");
    FILE *tmp = fopen("/tmp/probe-write", "w");
    require(tmp != NULL && fputs("write confined to scratch\n", tmp) >= 0 && fclose(tmp) == 0, "writable scratch");

    DIR *net = opendir("/sys/class/net");
    require(net != NULL, "network namespace inventory");
    for (struct dirent *p = readdir(net); p; p = readdir(net)) {
        require(!strcmp(p->d_name, ".") || !strcmp(p->d_name, "..") || !strcmp(p->d_name, "lo"),
                "loopback-only interfaces");
    }
    closedir(net);
    int fd = socket(AF_INET, SOCK_DGRAM, 0);
    require(fd >= 0, "isolated socket");
    struct sockaddr_in target = {.sin_family = AF_INET, .sin_port = htons(9)};
    require(inet_pton(AF_INET, "192.0.2.1", &target.sin_addr) == 1, "reserved test address");
    require(connect(fd, (struct sockaddr *)&target, sizeof target) == -1 && errno == ENETUNREACH,
            "no outbound route");
    close(fd);
    puts("I1D_JUDGE_ISOLATION_PROBE_PASS");
    return 0;
}

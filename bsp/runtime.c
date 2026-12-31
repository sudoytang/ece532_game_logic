#include <stddef.h>
#include <stdint.h>
#include <errno.h>
#include <sys/stat.h>
#include "xparameters.h"

extern char __bss_start[], __bss_end[], __sbss_start[], __sbss_end[];
extern char _heap_start[], _heap_end[];
typedef void (*init_fn)(void);
extern init_fn __init_array_start[], __init_array_end[];
extern init_fn __CTOR_LIST__[], __CTOR_END__[];
extern int main(void);

void run_game(void)
{
    for (char *p = __sbss_start; p < __sbss_end; ++p) *p = 0;
    for (char *p = __bss_start; p < __bss_end; ++p) *p = 0;
    for (init_fn *p = __init_array_start; p < __init_array_end; ++p) (*p)();
    for (init_fn *p = __CTOR_END__; p > __CTOR_LIST__;) (*--p)();
    main();
}

void outbyte(char c)
{
    volatile unsigned *uart = (volatile unsigned *)STDOUT_BASEADDRESS;
    while (uart[2] & 8) {}
    uart[1] = (unsigned char)c;
}

int write(int fd, const char *data, int len)
{
    for (int i = 0; i < len; ++i) outbyte(data[i]);
    return len;
}

void *sbrk(ptrdiff_t n)
{
    static char *end = _heap_start;
    char *old = end;
    if (n > _heap_end - end || n < _heap_start - end) {
        errno = ENOMEM;
        return (void *)-1;
    }
    end += n;
    return old;
}

int fstat(int fd, struct stat *s) { s->st_mode = S_IFCHR; return 0; }
int isatty(int fd) { return 1; }
int read(int fd, char *buf, int size) { return 0; }
int close(int fd) { return -1; }
int lseek(int fd, int pos, int whence) { return -1; }
int getpid(void) { return 1; }
int kill(int pid, int sig) { return -1; }
void _exit(int status) { for (;;) {} }

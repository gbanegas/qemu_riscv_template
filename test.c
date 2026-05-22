#include <stdlib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stdarg.h>

#include "hal.h"


static void hal_sendf(const char *fmt, ...)
{
    char buf[128];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);
    hal_send_str(buf);
}



int main(void)
{


    hal_send_str("====== TESTVEC START ======");

    hal_send_str("====== TESTVEC END ======");
    return 0;
}


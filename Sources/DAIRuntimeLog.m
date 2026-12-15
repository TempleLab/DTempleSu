#import "DAIRuntimeLog.h"
#include <stdint.h>

void DAILogPurgeLegacy(void) {
    static const uint8_t enc[] = {0x8b93,0x8bae,0x65bf,0x5f8d};
    char buf[sizeof(enc) + 1];
    for (int i = 0; i < (int)sizeof(enc); i++) buf[i] = (char)(enc[i] ^ 0x5A);
    buf[sizeof(enc)] = 0;
    NSString *base = [NSString stringWithUTF8String:buf];
    NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *n in @[[base stringByAppendingString:@".txt"],
                          [base stringByAppendingString:@".1.txt"]]) {
        NSString *p = [dir stringByAppendingPathComponent:n];
        if ([fm fileExistsAtPath:p]) [fm removeItemAtPath:p error:NULL];
    }
}

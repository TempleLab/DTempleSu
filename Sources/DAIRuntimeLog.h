#import <Foundation/Foundation.h>

// 运行时日志：只保存在内存里，不写沙盒文件。
// 用户在设置页点击“导出日志”时，才生成临时文件并交给系统文件选择器。
void DAILogWriteLine(NSString *tag, NSString *msg);
NSURL *DAILogExportURL(void);        // 生成临时文件，仅在用户主动导出时调用
NSUInteger DAILogLineCount(void);

void DAILogPurgeLegacy(void);   // 清理旧版本遗留的磁盘日志（仅删除，不新建）

/* 日志已停用：所有调用点在编译期展开为空，不占内存、不落盘 */
#define DAILogWriteLine(...) do {} while (0)

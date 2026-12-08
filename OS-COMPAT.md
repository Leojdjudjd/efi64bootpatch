# OS 兼容性测试

| OS | 版本 | GUI | 内核日志 | 结论 |
|---|---|---|---|---|
| Win10 x64 | 22H2 | 通过 | 通过 | 内层固件完整启动安装程序 |
| Alpine Linux x86_64 | 3.21 | 通过 | 通过 | 内层固件完整启动 live 系统 |
| Ubuntu Server | 24.04 | 待测 | 待测 | 待测 |
| FreeBSD | 14.2 | 待测 | 待测 | 待测 |
| Debian amd64 | 12 | 待测 | 待测 | 待测(可选) |

## 测试方法

    ./scripts/run.sh <ISO路径>

## 判断标准

- GUI: 有可视画面(内层 ramfb GOP 生效)
- 内核日志: 终端看到 Linux version / FreeBSD 等
- 结论: 全部通过 / 部分通过 / 不通过

## 记录

- Win10: [Bds] Loading driver at 0x... cdboot.efi 后 WinPE 内核起来，GUI 显示安装界面
- Alpine: 内层 BDS 加载 GRUB，Alpine 内核启动，GUI 显示 live 系统

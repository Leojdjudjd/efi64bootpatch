# efi64boot - 64-to-64 UEFI firmware chainloader

![Outer Logo](assets/screenshots/01-outer-blue.png)
![Inner Logo](assets/screenshots/02-inner-red.png)
![Win10 Installer](assets/screenshots/03-win10.png)


> **本项目依靠 DeepSeek AI 实现**，基于 [devtinoimao/efi32boot](https://github.com/devtinoimao/efi32boot) 深度修改。

64 位宿主固件（OVMF）通过一个普通 .efi 应用，把控制权移交给一个完整的内嵌 64 位 OVMF 固件。
两个固件用不同的地址空间，互不干扰。

## 它做了什么

    QEMU
     +- 外层 OVMF（MEMFD=0x800000，带 QemuVideoDxe）
         +- 外层 UEFI Shell
             +- startup.nsh: 创建 inner.txt -> 执行 loader.efi
                 +- loader.efi
                     +- 从 OVMF.fd 解析 PE32+ SEC 模块
                     +- 复制到 RAM 4GiB 以下 + DIR64 重定位
                     +- NOP 掉 12 处 CpuDeadLoop + debugcon 检测
                     +- 清 CR0.WP
                     +- RBP=BootFv + 64 位 jmp
                         +- 内层 OVMF（MEMFD=0x40000000，无 QemuVideoDxe）
                             +- SEC -> PEI -> DXE -> BDS
                                 +- 内层 UEFI Shell（检测到 inner.txt）
                                     +- 启动 ISO（ramfb GOP）
                                         +- Win10 安装程序 GUI

## 前置依赖

- EDK2 stable202505 以上（默认 $HOME/edk2）
- MinGW-w64、nasm、iasl、mtools、dosfstools
- QEMU 8.0+
- 64 位 Windows/Linux ISO（用于测试）

## 构建

    ./scripts/build-all.sh

依次编译：
1. 内层 OVMF（OvmfPkgX64.dsc，注释 QemuVideoDxe，MEMFD=0x40000000）
2. 外层 OVMF（OvmfPkgX64.dsc，带 QemuVideoDxe，MEMFD=0x800000）
3. Loader（BOOTX64.EFI）
4. ESP 镜像（含 Shell.efi、loader.efi、startup.nsh）

## 运行

    ./scripts/run.sh /path/to/windows.iso

## 关键技术点

### 1. 双 OVMF 构建（地址隔离）

外层用标准 MEMFD_BASE_ADDRESS = 0x800000，内层改成 0x40000000。
两边都在自己的地址空间里运行，SEC 里的 PCD 常量各自对齐。

### 2. PE32+ 支持

tools/gen_ovmf32.py 原本只识别 PE32（0x10b magic），加了 PE32+ 分支
（0x20b magic，8 字节 ImageBase，DataDirectory 偏移从 0x60 改 0x70）。

### 3. SEC assert 绕过

内层 SEC 从 SecCoreStartupWithStack 入口进入时，会撞上两类"前置检查失败"：

- debugcon 读回检查：IoRead8(0x402) 期望 0xE9，QEMU 的 isa-debugcon 是只写设备，
  读回 0xFF -> NOP 掉 jnz CpuDeadLoop
- CR3 / TempRam assert：SEC 假设从 reset vector 进来，CR3 指向
  PcdOvmfSecPageTablesBase -> NOP 掉 12 处 call CpuDeadLoop

### 4. CR0.WP = 0

内层想写外层标记为只读的页，CR0.WP=1 时会 #PF。清 bit 16（btr rax, 16）
后 CPU 允许内核态写只读页。

### 5. VGA vs ramfb

内层带 QemuVideoDxe 时会在 DxeCore 建 GCD 阶段卡在 Pml5=1 Pml4=2 --
QEMU 的 VGA BAR 状态和外层的 HOB 不一致。

解决方案：内层禁 QemuVideoDxe，两边都用 -vga none -device ramfb。
ramfb 是纯内存 framebuffer，无 PCI 枚举，无 GCD 冲突。

### 6. Marker 防递归

startup.nsh 第一次跑时创建 inner.txt 并执行 loader.efi。内层 BDS 重新加载
Shell.efi -> 同一个 startup.nsh 检测到 inner.txt -> 走"内层分支"
（启动 OS 或停在 Shell），不会再次执行 loader.efi。

## 已知限制

- 必须用 -vga none -device ramfb，VGA + ramfb 同时存在会再次触发 GCD 冲突
- 内层 GUI 依赖 ramfb 提供的 GOP
- 仅测试过 Win10 / Alpine Linux
- 内层 SEC 大小硬编码 0xEA44，换 OVMF 版本需要重新测量

## 目录结构

    .
    ├── main.c                  # loader 主体
    ├── transition.asm          # 64->64 跳转 + CPU 状态清理
    ├── ovmf32_blob.S           # 把 OVMF32.fd 嵌进 PE
    ├── Makefile
    ├── make_esp.sh             # 基础 ESP 组装脚本
    ├── OVMF32.fd               # 内层 OVMF 固件
    ├── BOOTX64.EFI             # 编译产物：loader
    ├── build/
    │   ├── outer/              # 外层 OVMF_CODE.fd + OVMF_VARS.fd
    │   ├── esp.img             # 最终 ESP 镜像
    │   └── dbgcon.log          # QEMU debugcon 输出
    ├── tools/
    │   └── gen_ovmf32.py       # 从 OVMF.fd 提取 SEC 参数
    └── scripts/
        ├── build-all.sh
        ├── build-inner.sh
        ├── build-outer.sh
        ├── build-loader.sh
        ├── make-esp.sh
        └── run.sh

## 致谢

本项目依靠 **DeepSeek AI** 实现，基于 [devtinoimao/efi32boot](https://github.com/devtinoimao/efi32boot) 深度修改。

原始项目是 64->32（64 位宿主引导 32 位 OVMF），本项目改成 64->64，
并额外解决了 PE32+ 解析、VGA/ramfb 隔离、双固件地址分离、SEC assert 绕过、
CR0.WP 清除、marker 防递归、内层 logo 区分等一系列问题。

## License

MIT

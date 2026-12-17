# gpustress-x for Linux

GPU 算力压测工具（Linux 版），和 Windows 版同一套内核与校验逻辑；**带图形界面**，也可以纯命令行运行。

- 校验为本：FP32 / FP64 / INT64 / FP16 / BF16 / TF32 / FP8 / INT8 / INT4 九类负载逐项 CPU 复核，算错一位即 FAIL。
- 目标机只需要 NVIDIA 驱动（`libcuda.so` / `libnvidia-ml.so`），**不需要装 CUDA Toolkit**。
- 二进制内置 16 份 cubin 架构镜像（sm_50 ~ sm_121）+ compute_121 PTX 兜底，一张卡一份，老驱动不认新代码。
- 完整文档（原理、数值含义、实测数据、已知限制）见 Windows 原版 README（仓库中为 `src/README.md`，发行包里叫 `README.md`），两者共用同一套 CLI 与输出。

![图形界面](screenshots/gui-running.png)

## 安装

**deb（推荐，Ubuntu 24.04 / Debian 12 系）**

```bash
sudo apt install ./gpustress-x_2.0.0_amd64.deb
```

安装后：应用菜单里出现 **gpustress-x** 图标；终端里 `gpustress-x`（命令行）与 `gpustress-x-gui`（图形界面）都在 PATH 中。
卸载：`sudo apt remove gpustress-x`。

**tar.gz（免安装）**

```bash
tar -xzf gpustress-x-2.0.0-linux-x86_64.tar.gz
cd gpustress-x-2.0.0-linux-x86_64
./gpustress-x-gui          # 直接开图形界面（自动找同目录的 gpustress-x）
# 或安装到 /usr/local：
./install.sh
```

## 图形界面（`gpustress-x-gui`）

```bash
gpustress-x-gui                  # 打开独立窗口（默认 Firefox 应用模式：无地址栏/标签栏）
gpustress-x-gui --no-browser     # 只起本地服务，把地址打印出来
gpustress-x-gui --port 8765      # 固定端口
gpustress-x-gui --browser auto      # 改用桌面默认浏览器应用模式
gpustress-x-gui --browser default   # 用系统默认浏览器普通标签页打开
```

界面是一个本机 Web 应用（只监听 `127.0.0.1`，Python 3 标准库实现，无第三方依赖），透传调用 `gpustress-x` 二进制本身，
所以**界面上的数字、日志、报告与命令行完全同源**。功能对应 Windows 版：

| 区域 | 内容 |
|---|---|
| 顶栏 | 显卡下拉（多卡可切「全部 N 张 GPU｜批量测试」）、规格行（架构 / SM 数 / 显存 / 本次功耗上限）、3 套主题（午夜 / 石墨 / 晨雾）、状态胶囊（空闲 / 前置自检中 / 测试运行中 / ✓ 测试通过 / ✕ 测试失败 / ✕ 已中断） |
| 左侧配置 | 测试模式（stress / memtest / fill / bench；gfx 仅 Windows 置灰）、测试时长预设 + 自定义分钟（上限 7 天，非法值标红不生效）、显存占用 5~98%、温度保护阈值（到达立即停止，0 关闭）、九项负载开关（点亮=本次参与，至少保留一项） |
| 实时监控 | 核心温度、功耗/上限、GPU 占用、显存占用、核心/显存频率、风扇转速、降频状态（热降频 / 功耗触顶），每秒 NVML 采样；批量模式给汇总 + 逐卡明细 |
| 实时算力 | 九个格子对应九类负载，数值解析自压测进程的实时进度行 |
| 趋势曲线 | 温度、功耗两条曲线 + 温度阈值虚线，自动 Y 轴，鼠标悬浮看某秒的精确读数 |
| 本次运行 | 运行中显示进度；结束后显示 ✓ 通过 / ✕ 失败 / ✕ 已中断、峰值温度、最高功耗、校验错误、带宽/算力，并可下载 CSV / JSON 报告 |
| 运行日志 | 自动分色（蓝=实际命令行、黄=警告/跳过、红=失败/保护中断、绿=通过、白=常规），自动跟随（上翻即暂停，点右上角回到底部） |

行为细节：

- 点「开始测试」会先自动跑一次 `--preflight`，自检失败会记红字并拒绝启动（日志里能看到逐项 OK/WARN/FAIL）。
- 报告写在 `~/gpustress-x-reports/report-<时间戳>.csv|json`（可用环境变量 `GPUX_REPORTS` 改目录），界面里直接下载。
- **温度保护**与手动「停止测试」一样：立即终止压测进程，本次判「已中断」、不生成报告（与 Windows 版行为一致）。
  手动停止 / 温度保护触发都会在日志最后写一行 `已停止：…（测试未完成，未生成报告）`。
- `stress` 模式下 Windows 版默认并行跑一份 Direct3D 伴随负载（让任务管理器 3D 图有读数）；Linux 没有 Direct3D，会自动跳过并在日志里写一行 `3D companion off` 提示，计算校验不受影响。
- 配置（模式/时长/显存/阈值/负载开关/主题/显卡）记在浏览器 `localStorage`，下次打开沿用。
- 多卡批量：`-m` 按每张卡各自空闲显存计算，报告里逐卡一行；监控九宫格是汇总值（温度取最热、功耗取合计）。

为什么不是 GTK/Qt 原生窗口：要保证在任意 x86-64 Linux 桌面「拷过去就能跑」，不引入 GUI 工具链依赖。
启动时默认优先用「Firefox」尝试 `--app=URL` 应用模式（可用 `--browser auto` 改为桌面默认浏览器优先，
或 `--browser default` 直接用系统默认浏览器标签页）；Firefox 没装或启动失败就自动试其它已装浏览器，
最后用 `xdg-open` 交给默认浏览器打开目标地址，每一步都会在终端打印 `browser:` / `[warn]` 结果便于排查。
打开的是独立应用窗口（任务栏独立图标、无浏览器工具栏，体验接近原生窗口）。
浏览器子进程会去掉 shell 里的 `http_proxy` 等代理变量并显式设置 `NO_PROXY=127.0.0.1,localhost,::1`，
避免本地地址被代理劫持；脚本本身不需要任何第三方 Python 包。
`gpustress-x-gui` 自带 `--no-browser`，没有图形环境时也能当本地控制台面板用。

## 命令行

用法与 Windows 版 `gpustress --cli ...` 完全一致，只是 Linux 版不需要 `--cli`：

```bash
gpustress-x -l                                   # 只看卡和实时温度/功耗
gpustress-x --preflight                          # 驱动 / NVML / 显卡 / 内嵌 cubin / 显存 体检
gpustress-x --selftest                           # 3 秒自检
gpustress-x -t 60 -m 80                          # 默认 stress 60 秒，占 80% 空闲显存
gpustress-x --mode memtest -t 600                # 显存坏块寻址校验 10 分钟
gpustress-x --mode fill -t 300                   # 满带宽写入 5 分钟
gpustress-x --mode bench -t 60                   # 峰值跑分 1 分钟（不校验）
gpustress-x --loads fp8,int8 -t 60               # 只跑指定的负载
gpustress-x -t 60 --csv r.csv --json r.json      # 出报告
```

完整参数表与输出字段含义见 Windows 原版 README 第三节、第四节。退出码：`0` 通过 / `1` 校验发现错误 / `2` 环境或参数问题。

## 从源码构建

需要：CUDA Toolkit（`nvcc`）、`g++`（C++17）、`python3`。`build.sh` 会自动在 `/usr/local/cuda*/bin` 里找 `nvcc`。

```bash
cd src
./build.sh
./gpustress-x --preflight && ./gpustress-x --selftest
```

- 构建产物 `src/gpustress-x` 可执行文件依赖 `src/gpustress.cpp`、`gfx3d.cpp`（Linux 下为空实现）、`kernels_data.cpp`（由 `gen_header.py` 从 `cubins/` 生成）。
- 本包用 CUDA 13.0 编译：新编了 sm_75/80/86/89/90/100/103/110/120/121 与 compute_121.ptx；
  CUDA 13 已不再支持的旧架构（sm_50/52/60/61/70、sm_101）沿用预置 cubin，所以 `cubins/` 里一共 16 份 cubin 加 PTX。
- GUI 是纯脚本（`gui/gpustress-x-gui` + `gui/gui.html`），改完刷新窗口即可，无需重新编译。

## 目录说明

仓库目录（tar.gz 解压后的根目录结构类似：本文件名为 `README-LINUX.md`，Windows 原版文档为 `README.md`，桌面入口与图标在 `gui/` 下）：

```
gpustress-x                    命令行二进制（Linux x86-64）
gpustress-x-gui                图形界面启动器（tar 包根目录的转发脚本；安装后位于 bin）
gui/gpustress-x-gui            图形界面实际入口（Python 3 标准库本地服务）
gui/gui.html                 界面页面（由 gpustress-x-gui 提供）
gui/gpustress-x-gui.desktop    桌面菜单入口
gui/gpustress-x.png            应用图标
src/                         全部源码与构建脚本（build.sh、kernels.cu、gpustress.cpp、gfx3d.*、gen_header.py、cubins/）
src/README.md                Windows 原版完整文档（原理 / 参数 / 输出字段 / 限制）
packages/                    deb 与 tar.gz 发行包
screenshots/                 GUI 运行截图
make-packages.sh             重新生成发行包
README.md                    本文件
```

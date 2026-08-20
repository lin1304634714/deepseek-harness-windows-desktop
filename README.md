# DeepSeek Harness Windows 桌面部署包

这个目录把官方 DeepSeek Harness Web UI 封装成了可双击启动的 Windows 桌面程序。启动器会在后台运行本地服务，等待服务就绪后，用 Microsoft Edge 或 Google Chrome 的应用窗口模式打开 `http://127.0.0.1:3080`。如果没有可用的应用模式浏览器，则使用系统默认浏览器。

> 本项目是社区制作的 Windows 启动封装，并非 DeepSeek 官方发行的桌面客户端。DeepSeek Harness 本体来自 [deepseek-ai/deepseek-harness](https://github.com/deepseek-ai/deepseek-harness)。

DeepSeek Harness 目前仍处于开发者预览阶段，可能出现不兼容更新。本部署包固定使用 `@deepseek-ai/dsh@0.1.0-rc.8`，与当前官方快速入门文档保持一致，并避免每次安装得到不同版本。

## 一、最快部署

### 环境要求

- Windows 10 或 Windows 11
- Node.js `22.19.0` 或更高版本；也支持 Node.js 24 及以上版本
- 可访问 npm 软件源（安装由 Node.js 自带的 Corepack 调用 pnpm 完成）
- 一个 DeepSeek API Key；可以在启动后的设置页面填写，不需要写入本部署包

### 部署步骤

1. 下载仓库，或在希望作为默认工作区的目录中运行：

   ```powershell
   git clone https://github.com/lin1304634714/deepseek-harness-windows-desktop.git
   cd deepseek-harness-windows-desktop
   ```

   没有 Git 时，也可以从 GitHub 下载 ZIP 并解压。
2. 双击 `一键安装.cmd`。
3. 安装脚本会检查 Node.js、安装固定版本依赖，并在桌面创建：
   - `DeepSeek Harness`：启动或打开应用。
   - `关闭 DeepSeek Harness 服务`：停止后台服务。
4. 首次打开后进入“设置 → 模型”，填写 DeepSeek API Key 并保存。
5. 点击“选择工作区”，添加并选择需要让智能体访问的项目目录。

API Key 会由 DeepSeek Harness 保存到用户级凭据目录，不会写入本部署包，也不应提交到 Git。

## 二、日常使用

- 双击桌面的 `DeepSeek Harness`。第一次会启动后台服务，之后重复双击只会打开应用窗口。
- 关闭应用窗口不会自动停止后台服务，因此再次打开会更快。
- 不再使用时，双击桌面的 `关闭 DeepSeek Harness 服务`。
- 也可以直接双击本目录中的 `启动-DeepSeek-Harness.cmd` 和 `停止-DeepSeek-Harness.cmd`。

## 三、配置工作区、端口和打开方式

编辑 `settings.json`：

```json
{
  "workspace": "..",
  "port": 3080,
  "openMode": "app"
}
```

- `workspace`：DeepSeek Harness 启动时的默认文件系统位置。相对路径以本部署包目录为基准，`..` 表示部署包的上一级目录；也可以写绝对路径，如 `D:\\Projects`。
- `port`：本地 Web 服务端口。端口冲突时可改成其他值，例如 `3081`。
- `openMode`：`app` 使用 Edge/Chrome 应用窗口；改成 `browser` 则使用默认浏览器。

修改端口后，请先停止旧服务，再重新启动。

## 四、更新或重新安装

当前版本写在 `package.json` 的 `dependencies` 中。需要升级时：

1. 先双击 `关闭 DeepSeek Harness 服务`。
2. 把 `package.json` 中 `@deepseek-ai/dsh` 的版本改成需要的版本。
3. 删除 `pnpm-lock.yaml`。
4. 再次双击 `一键安装.cmd`。

不要直接使用不固定版本的自动升级用于团队分发；DeepSeek Harness 处于开发者预览阶段，升级后应先验证启动、模型配置和工作区读写。

## 五、故障排查

### 提示没有 Node.js 或版本不支持

安装官方 Node.js 22 LTS（至少 `22.19.0`）或 Node.js 24 以上版本，重新打开终端或重启电脑后，再运行 `一键安装.cmd`。

### 端口被占用

先运行 `停止-DeepSeek-Harness.cmd`。如果仍提示占用，请编辑 `settings.json`，把 `port` 改为未使用的端口。

### 窗口没有打开

在浏览器中手动访问 `http://127.0.0.1:3080`。如果修改过端口，请使用对应端口。

### 服务启动失败

查看：

- `logs/server.err.log`
- `logs/server.out.log`

依赖损坏时，重新运行 `一键安装.cmd`。它会按照 `pnpm-lock.yaml` 恢复已验证的依赖版本。

### 模型不可用

打开“设置 → 模型”，确认 API Key 已保存并选择了可用模型。DeepSeek 官方 API Key 可从 [DeepSeek 开放平台](https://platform.deepseek.com/)获取。

## 六、安全说明

- 服务默认只监听 `127.0.0.1`，不会直接暴露给局域网或互联网。
- 不要把 API Key 写入 `settings.json`、脚本或共享文档。
- 只把确实需要访问的目录添加为工作区，并留意 Web UI 中的操作审批提示。
- `node_modules` 和 `logs` 不需要复制给其他人；对方运行一键安装脚本即可生成。

## 七、官方资料

- [官方快速入门](https://deepseek-harness.github.io/deepseek-harness/guide/quickstart)
- [DeepSeek Harness GitHub](https://github.com/deepseek-ai/deepseek-harness)
- [DeepSeek 开放平台](https://platform.deepseek.com/)

## 八、许可证

本仓库中的 Windows 启动与安装脚本采用 [MIT License](LICENSE)。DeepSeek Harness 本体及其依赖分别遵循各自的许可证。

# 菜单栏图标资产

此目录包含 12 张运行时 PNG。它们都是透明背景的 template mask：可见像素为纯白，形状由 alpha 通道承载，运行时由系统着色。

## PNG 清单

| 文件 | 尺寸 | 用途 | 生成来源 |
|---|---:|---|---|
| `openai-blossom-template-16.png` | 16x16 | OpenAI provider 识别，1x | OpenAI Blossom 标记的既有 mask |
| `openai-blossom-template-20.png` | 20x20 | OpenAI provider 识别，1.25x | OpenAI Blossom 标记的既有 mask |
| `openai-blossom-template-32.png` | 32x32 | OpenAI provider 识别，2x | OpenAI Blossom 标记的既有 mask |
| `openai-blossom-template-64.png` | 64x64 | OpenAI provider 识别，4x | OpenAI Blossom 标记的既有 mask |
| `claude-template-16.png` | 16x16 | Claude provider 识别，1x | Claude 标记的既有 mask |
| `claude-template-20.png` | 20x20 | Claude provider 识别，1.25x | Claude 标记的既有 mask |
| `claude-template-32.png` | 32x32 | Claude provider 识别，2x | Claude 标记的既有 mask |
| `claude-template-64.png` | 64x64 | Claude provider 识别，4x | Claude 标记的既有 mask |
| `relay-template-16.png` | 16x16 | 中立 relay/route 识别，1x | 项目自有 `relay-template.svg` |
| `relay-template-20.png` | 20x20 | 中立 relay/route 识别，1.25x | 项目自有 `relay-template.svg` |
| `relay-template-32.png` | 32x32 | 中立 relay/route 识别，2x | 项目自有 `relay-template.svg` |
| `relay-template-64.png` | 64x64 | 中立 relay/route 识别，4x | 项目自有 `relay-template.svg` |

16/20/32/64 四种尺寸共同支持菜单栏渲染和高分辨率离屏合成。relay PNG 由 `rsvg-convert` 从同目录 SVG 按目标尺寸渲染，再将 RGB 规范为纯白并保留 alpha。

## 权利与使用范围

`openai-blossom-template-*` 和 `claude-template-*` 仅用于标明数据对应的 provider。OpenAI、ChatGPT、Claude、Anthropic 及相关标记和商标归各自权利人所有；这些 provider 标记不属于本项目的 MIT 许可范围。本项目与 OpenAI、Anthropic 均无隶属关系，也不代表任何一方对本项目的认可或背书。此处不声称获得任何商标授权。

`relay-template.svg`、对应的 `relay-template-*.png`，以及 `../Brand/QuotaRosette.svg` 和生成的 QuotaRosette 应用图标，均为项目自有资产，随项目按 MIT 许可提供。

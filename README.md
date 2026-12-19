# ai-seamless-terrain · 无缝不重复的 AI 游戏地形

一个可安装的 Agent Skill：把「AI 一铺就割裂、像大型复读机」的游戏地图，变成**无缝、不重复、可随机、体积小 170 倍**的地形系统。

> 方法论来自抖音《无日港开发日志》第 2 集《什么！？4张图做出无缝不重复的地形！》，作者 **阿济 / Renzo AI**（2026-12-12）。本仓库把视频里的思路整理成可执行步骤，并补上能直接跑的算法实现与 Godot 代码。

## 一句话方案

| 地表 | 方法 | 关键动作 |
|---|---|---|
| 规整砖墙 / 石板 | **十字重绘** | 横竖错位 50%，断层涂品红 `#FF00FF`，丢给 AI 补图 |
| 草地 / 碎石 / 水面 | **只画一次原图 + 算法** | Image Quilting 弯曲裁切 + 四层 16 格双网格笔刷 |
| 交互层 | 加第 5 张小图 | 5KB 沫花图 → 水波纹、雪地脚印、踩草分浪 |

**口诀：砖墙走十字重绘，自然地表走原图加算法。**

## 为什么不直接让 AI 画一张超大整图

原型 Demo 阶段拿整图验收视觉没问题，正式开发有两个硬伤：

1. **体积差约 170 倍**：1 张 8K 整图 PNG 就 60MB+；4 张无缝小图 + 全套笔刷只有 356KB。
2. **没法随机**：想改一条弯道或一段水岸，就得整张重画。

## 三条铁律

1. 别让模型「边缘羽化」——交界像素会瞬间糊掉，铺开就是脏毛边。要硬边 0/1 轮廓咬合。
2. 像素图只许整数倍缩放（1×/2×/3×），否则出 Mixels 畸变。
3. 砖墙靠重绘、自然地表靠算法，别拿一种方法硬套两种地表。

## 仓库内容

```
ai-seamless-terrain/
├── SKILL.md                      # 技能本体：决策树、两套方法、验收清单、失败模式
├── references/
│   ├── image_quilting.py         # 绕石弯曲裁切拼接（numpy + Pillow，可直接跑）
│   └── dual_grid.gd              # Godot 4.4 TileMapLayer 双网格自动圆角笔刷
└── README.md
```

## 安装为 Agent Skill

把整个目录放进你的 skills 目录即可（DeepSeek Harness / Claude Code 通用 SKILL.md 格式）：

```bash
# DeepSeek Harness
git clone https://github.com/<you>/ai-seamless-terrain.git \
  ~/.dsh/profiles/desktop/skills/ai-seamless-terrain

# Claude Code
git clone https://github.com/<you>/ai-seamless-terrain.git \
  ~/.claude/skills/ai-seamless-terrain
```

## 快速开始

```bash
pip install numpy pillow

# 用一张地表原图拼出 1024x1024 无缝大地图（重叠带 24%）
python references/image_quilting.py grass.png out.png --size 1024 1024 --patch 128
```

Godot 4：把 `references/dual_grid.gd` 挂到视觉 `TileMapLayer` 上，`logic_layer` 指向逻辑层，
`position = Vector2(-tile_w/2, -tile_h/2)`，准备 4×4 的 16 格 atlas，然后只往逻辑层刷格子。

## 实测参数（原作者）

| 项 | 值 |
|---|---|
| 重叠带 | 20%–25% |
| 512px 单块拼接耗时 | ~0.2s |
| 接缝色差下降 | ~80% |
| 额外生图次数 | 0 |
| 双网格层数 | 4（草地/碎石/水面/石板），各 16 格 |
| 视觉层偏移 | (-0.5, -0.5) 格 |
| 全套资产 | 356KB（对比 8K 整图 60MB+） |

## License

MIT。方法论归原作者，代码与整理为本仓库贡献。

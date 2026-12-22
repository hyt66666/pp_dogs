# pp_dogs · 毛孩子之家

一个 3D 小屋，里面住着猫、狗、兔子，屋外有草地、湖和慢慢走动的恐龙。可以在浏览器里当网页玩，也可以挂成 Mac 的动态桌面壁纸。

- **网页版**：`http://localhost:8765/` —— 能撸毛、投喂、扔毛线球、拖动宠物、拍照、看日记相册
- **壁纸版**：`http://localhost:8765/?wallpaper=1` —— 同一个页面，隐藏所有按钮、静音、镜头铺满屏幕、跟着真实时间和天气走

两个版本共用一份存档和相册（存在本地服务里），网页版在前台时以网页版为准，关掉后壁纸自动接手。

## 环境要求

- macOS（壁纸用 Plash；本地服务查天气时会调用系统自带的 `/usr/bin/curl`）
- Python 3.8+，只用标准库，不用装任何依赖
- 能联网：页面会从 CDN 加载 three.js；实时天气从 [Open-Meteo](https://open-meteo.com/) 查（免费、无需 key）

## 启动 localhost:8765

```bash
git clone https://github.com/hyt66666/pp_dogs.git
cd pp_dogs
python3 server.py 8765
```

然后在浏览器打开：

- 网页版：<http://localhost:8765/>
- 壁纸版：<http://localhost:8765/?wallpaper=1>

> 必须用 `server.py` 启动，不要用 `python3 -m http.server`：存档、相册、实时天气都靠它的 `/api/*` 接口（没有接口时页面也能跑，但存档只存在各自浏览器里、天气退回随机）。

服务只监听 `127.0.0.1`，存档和照片保存在项目下的 `data/`（已在 `.gitignore` 里，不会提交）。

## 设成桌面壁纸（Plash）

1. 在 Mac App Store 安装免费的 **Plash**
2. 菜单栏 Plash 图标 → **Add Website** → 填 `http://localhost:8765/?wallpaper=1`
3. 想在壁纸上直接撸毛/拖动宠物，打开 Plash 的 **Browsing Mode**

## 开机自动启动（launchd）

壁纸要一直有服务在跑，建议设成开机自启。仓库里有模板 `deploy/com.local.pet-cafe.plist.example`，在项目目录下执行，把里面的 `__PYTHON3__`、`__PROJECT_DIR__` 换成你自己的路径再装：

```bash
sed -e "s#__PYTHON3__#$(which python3)#" -e "s#__PROJECT_DIR__#$(pwd)#g" deploy/com.local.pet-cafe.plist.example > ~/Library/LaunchAgents/com.local.pet-cafe.plist
```

```bash
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.local.pet-cafe.plist
```

改了 `server.py` 后重启服务（只改 `index.html` 刷新页面即可，不用重启）：

```bash
launchctl kickstart -k gui/$(id -u)/com.local.pet-cafe
```

取消开机自启：

```bash
launchctl bootout gui/$(id -u)/com.local.pet-cafe && rm ~/Library/LaunchAgents/com.local.pet-cafe.plist
```

日志在 `/tmp/pet-cafe.log`。

## 实时天气

`server.py` 里的 `WEATHER_CITY` 默认是杭州（只用城市级坐标），每 15 分钟查一次 Open-Meteo，把天气代码换成晴 / 多云 / 雨 / 雪，雨雪大小跟实际降水量走。换城市就改这里的经纬度，然后重启服务。

## 项目结构

| 路径 | 说明 |
|---|---|
| `index.html` | 整个 3D 场景和逻辑（three.js 0.170，单文件） |
| `server.py` | 本地服务：托管页面 + 存档 / 相册 / 天气接口 |
| `models/` | 猫狗兔和恐龙的 GLB 模型（mint.gg，CC0） |
| `deploy/` | 开机自启的 launchd 模板 |
| `data/` | 运行时生成的存档和照片（不提交） |
| `CLAUDE.md` | 开发约定和各系统说明 |
| `_dbg.js`、`_glbview.html` | 调试用的小工具 |

## 开发 / 测试

- 改完刷新页面就生效
- 测试时在网址后面加 `?nosync=1`，页面完全不碰共享存档和相册，免得把测试数据写进真实存档
- 网页版顶部有时间条：拖动可以实时调整一天中的时间（太阳、阴影、天空跟着变），手动时点「回到现在」恢复「实时」，跟真实时钟走；壁纸版始终跟真实时钟
- 湖里的鸭子：手型模式下点一下撸、按住拖动拎起来（扔到岸上会自己摇摇摆摆走回湖里）；喂食模式点鸭子喂零食、点湖面撒面包屑，鸭子会游过来抢
- 院子里的小生物：荷叶上的青蛙、湖面上的蜻蜓、偶尔跃出水面的锦鲤、屋后树上的松鼠；稀有访客（狐狸、小鹿、刺猬）偶尔溜进院子，还有雨后彩虹 / 双彩虹、深夜流星
- 图鉴（日记本第三页）：拍照时画面里出现的小生物和天象会自动收录，一共 15 种，稀有访客出现时会提醒去拍
- 布景（工具栏「布景」或按 `5`）：选路灯、长椅、花丛、灌木、小树、木栅栏、狗屋、信箱，点草地放下；「挪动」拖已有摆件，`Q`/`E` 旋转，`Del` 删除，「拆除」点哪删哪，「默认」恢复初始布局。布局存进共享存档，壁纸同步显示
- 设置（左上角状态条的齿轮）：分辨率（100% / 75% / 50%）和画质（流畅 / 均衡 / 高清 / 极致）分开设，默认 100% + 高清；极致多了软阴影（离得越远越虚）、清晨傍晚的光柱、环境光遮蔽、更细抗锯齿和密草，很吃显卡；低配电脑卡的话先降分辨率再降画质。设置会同步到桌面壁纸
- 网页版快捷键：`1`–`5` 切换撸毛 / 投喂 / 毛线球 / 激光笔 / 布景，`G` 集合，`P` 拍照，`N` 昼夜，`W` 预览天气，`J` 日记相册，`T` 巡游，`M` 声音，`R` 回到默认视角，`L` 收起 / 展开右侧宠物栏（也可以点栏头的 › 收起、右上角「毛孩子」小标签展开，状态记在本机）

## 素材

猫、狗、兔、恐龙模型来自 [mint.gg](https://mint.gg/free-3d-models)，CC0 公共领域授权。

## 前院

- **菜园**：胡萝卜 3 天、番茄 4 天、向日葵 5 天、南瓜 6 天成熟（真实时间），下雨长得更快。点菜地浇水（2 小时一次），熟了再点就收获。兔子会溜进去偷吃胡萝卜。
- **野餐角和篝火**：白天天气好时，宠物会去野餐布边坐坐；天黑没下雨就点起篝火，它们围过去打瞌睡。
- **游乐场**：跨栏、钻圈、隧道、跷跷板、沙坑。宠物会自己去跑，把它拎到起点的格子垫上放下就开跑并计时，记录最快成绩。
- 都能在「布景」里挪走或删掉，点「默认」恢复。

# 毛孩子之家

Three.js 单文件项目（`index.html`），launchd 服务 `com.local.pet-cafe` 在 127.0.0.1:8765 提供静态服务。用户用 Plash 把 `http://localhost:8765/?wallpaper=1` 设成 Mac 桌面壁纸。

## 规则：网页版和壁纸必须保持一致
- 任何修改（场景道具、贴图、文案、宠物行为）都要同时作用于网页版和壁纸模式，不能只改其中一个。
- 场景内容不要用 `if(WP)` / `if(!WP)` 开分支。`WP` 只用于壁纸专属的差异：隐藏 UI 面板、静音、镜头铺满屏幕、自动投喂、昼夜跟随真实时间。
- 改完要分别打开 `http://localhost:8765/` 和 `http://localhost:8765/?wallpaper=1` 验证。

## 其他
- 风格是「家里的屋子」，不要加咖啡馆元素（菜单、吧台咖啡机、咖啡杯、招牌、营业类文案）。
- 外景在 `buildOutdoor()` / `updOutdoor()`：草地、屋右侧的大湖（用户要湖/池塘，不要泳池）、屋后林地 + 远处森林山丘。镜头在右前方，朝镜头那侧不种树免得挡画面。取景 `homeCam()` 按 `FIT_PTS`（屋子 + 湖 + 屋后一块）计算，两种模式共用。
- 比例：约 2.2 场景单位 = 1 米（按猫狗实测）。新加的东西要按真实比例。
- 恐龙：`models/dinos/` 下 mint.gg 的 CC0 静态模型（腕龙、剑龙各一只，用户要求每种只留一只；用户嫌霸王龙丑、三角龙像犀牛，都不要），`prepDino()` 按 `DINO_RIGS` 的骨点自动蒙皮。每种一个活动半径环 `zone`，只在屋子背后那一半，在林地里绕树走（`TREES`）。风格要和屋子统一：法线贴图压到 30%、哑光，用 `dinoRecolor()` 映射到柔和的马卡龙配色（身体 a→b，背板/角等高饱和部分 c→d），不要原模型那种写实灰褐皱皮；同种的两只用不同柔和配色，不要压暗的 tint。mint.gg 的 cartoon 系列恐龙是 Q 版玩具（大头短腿、带底座），比例不合，不要用。影子 = 沿太阳方向的平面投影（`DINO_SHADOW`）+ 很淡的接地阴影（`DINO_AO`）；不要大圆黑斑，也不要完全没影子。步长由髋高算，脚不打滑。
- 宠物走路：步频按实测有效腿长 `calibGait()` 和 `GAIT_K` 算，着地那半拍腿往后蹬。改步态后要实测脚着地速度 ≈ 0（不能滑步）。
- 宠物出门：`outWish()`（狗最爱出门，活泼猫/兔偶尔），从 `DOORS` 跳下地台到院子 `YARD`（屋前 + 屋右，不去屋后恐龙区），院子里用 `yardRoute()` 绕灌木/湖。狗会 `goSwim` 下湖游泳。出门后至少玩 20 秒，真饿/真困或待满 `outMax`（夜里打 45 折）才 `goHome`——用户嫌过"刚出门就回去"。投喂只叫真饿的（饱食 <35）回家，集合会先叫回家；毛线球、激光笔不召唤在外面的。游泳用单独的狗刨动作（`this.swimming` 时腿部前划后蹬、抬头、身体沉到躯干中线在水面 `swimY()`），不能用走路步态；湖水是透明的，水下的腿能透过水面看到。拖动可以放到屋里、院子和湖里（掉进湖里就游一会儿再上岸），屋后林地不让放。
- 防穿模：相机 near=1（far=900 时 near 太小深度精度不够，贴近的面会闪）；地台顶面 -.03 和地板拉开。宠物趴/坐/睡/打滚时用 `groundFix()` 实测蒙皮最低点，把 torso 抬到不陷进地板（`liftT`/`lift`，要抬立刻抬、放下慢慢放），游泳时不抬。
- 服务：`server.py`（只用标准库，launchd 跑它，监听 127.0.0.1:8765），托管页面 + `/api/state`（心跳/选主/取存档）、`/api/save`（只有主能写，日记取并集）、`/api/bye`、`/api/photos`。数据在 `data/`（`save.json`+`.bak`、`photos/*.jpg`、`photos.json`），`data/save.json` 不对外。
- 共用存档：壁纸（Plash）和网页版（Chrome）共用 `data/save.json`。同一时间一个"主"写：网页版在前台 prio 2 > 壁纸 prio 1，网页版切后台/关掉会 `bye` 立刻让出。跟随者每 5 秒 `syncTick()` 拿主的新存档 `applyRemote()`，不写日记、不自动拍照、不做离线补算。拿到"别人写的、更新的存档"时不管自己是主是从都先应用，免得回到前台把对方的变化盖掉。localStorage 只做备份，服务连不上时退回本地。
- 存档内容：宠物档案/需求/亲密度、关系 `REL`、日记 `DIARY`、`FLAGS`、天气；回来按离开时长补算。相册走服务 `/api/photos`（最多 60 张），服务不在时退回 IndexedDB，连上后自动搬过去。
- 测试注意：在 Claude 的浏览器面板里测试一律加 `?nosync=1`（完全不碰共享存档/相册）。不加的话测试页会当"主"把测试状态写进真实的 `data/`，覆盖主人的存档。
- 太阳：`sunDirAt(tod)` 按时间算方向和高度（右边 +x 是东：清晨从右边升起，中午在左前方高处，傍晚落到左后方），`updSun()` 每帧移动太阳、更新共用光线方向 `LIGHT_DIR`。阳光强度/颜色随高度变（低时暗、暖）。树影是实例化平面投影（`treeShadowMat`，跟太阳转、低时拉长、夜里/阴天变淡），恐龙影也用 `LIGHT_DIR`；院子近处的立体物件（灌木、路灯、长椅、石头）开真实阴影。
- 时间/天气：`tod`（小时）驱动 `nightOf`/`duskOf` 平滑昼夜和晚霞；壁纸跟真实时钟；网页版顶部有时间条 `#timebar`（`TIME.live` 为真时跟真实时钟，拖动后变手动停在拖到的时刻，手动时圆按钮变成返回图标，点了回到实时；故意做得很小，别再加宽），按 N 也会变手动并快进。`WX` 天气跟杭州实时天气走：`server.py` 的 `/api/weather` 每 15 分钟用系统 `/usr/bin/curl` 查 Open-Meteo（城市级坐标，python.org 版 Python 没装证书所以不用 urllib），把 WMO 代码换成 clear/cloudy/rain/snow + 雨雪大小 `inten`；页面 `fetchRealWeather()` 5 分钟问一次，`#wxBtn` 显示「晴 4°」。手动天气：顶部 `#wxBtn` 打开 `#wxPanel`，存在 `FLAGS.wxSet={on,kind,k 大小 0~1}`，一直保持到选「跟随实时」，随存档同步到壁纸；判断手动用 `wxManual()`，选天气的逻辑都在 `wxFollow()`，W 键按 实时→晴→多云→雨→雪 循环。没手动时跟实时走，查不到才随机。雨雪大小主要靠粒子数量（`setDrawRange`）。`updSky()` 管雨雪粒子、积雪、背景层。下雨宠物不出门、在外面的回家。
- 外面的小生命 `updLife()`：萤火虫（夜）、蝴蝶（白天，会停在灌木/草地上歇，别改成一直飞——用户说像苍蝇）、鸟群、跳鱼、树随风摇。
- 院子玩法：狗刨坑 `dig`、游泳追鸭子（鸭子会躲）、猫上窗台 `watch` 看恐龙/鸟、毛线球能扔到院子和湖里（狗出门去追、下湖顶回岸）。
- 宠物×恐龙：`dinoReact()` 狗冲恐龙叫 `bark`，胆小的在外面跑回家；腕龙隔 3~6 分钟 `startPeek()` 走到后墙外低头探进来，屋里胆小的躲到沙发边 `cower`；恐龙脚步扬尘+闷响。
- 关系/作息：`rel()/bumpRel()`，≥40 好朋友（社交、一起睡、一起出门），≤-30 死对头（碰到哈气）；早上撒欢、晴天去有真实阳光的地方晒太阳（`SUNBEAM.spot()`：太阳在房子后面时按后窗沿光线方向投到地板上算光斑，太阳在前面时去敞开的前半边；不要再画假的发光光斑——会过曝，而且和真实太阳方向对不上）、晚上扎堆、深夜多睡。档案卡显示好朋友/死对头。
- 日记本 + 相册：工具栏 📔 / J 键；有趣时刻 `autoPhoto()` 自动拍（10 分钟最多一张）。
- 改代码的坑：别在一行代码中间插 `// 注释`（会把后面的代码吞掉，之前吞掉过地台和探头逻辑）；行内注释用 `/* */`。改完跑语法检查。
- 改完刷新页面即可生效；重启服务用 `launchctl kickstart -k gui/$(id -u)/com.local.pet-cafe`。
- 网页 UI 风格：毛玻璃质感（结构参考本地自测工作台 8650），但配色用我们自己的暖色（奶油底、棕色字 `--g-txt`、橙色强调 `--g-indigo`/`--g-primary`，变量名保留历史叫法），别换回蓝紫。侧栏、工具栏、时间条、状态条都是 `.glass`。令牌在 `:root` 的 `--lg-*`/`--g-*`，面板加 `.glass`；工具栏图标是 `ICONS` 里的线条 SVG，用 `<span class="ic" data-i="名字">` + `setIcon(el,名字)`，动态切换（入夜/天气/声音/时间条）也只能走 `setIcon`，别再塞 emoji 文本。
- 右侧宠物栏大屏可收起：`body.sideFold` 控制，`setSideFold(v)` 存 `localStorage.pp_sideFold`（纯 UI 偏好，不进共享存档）；收起后右上角显示 `#sideTab`。小屏（≤820px）仍是工具栏「毛孩」按钮的抽屉 `#side.open`。
- 恐龙活动范围：`DINO_RIGS` 的 `home` 是出生/常待的近处环，`zone` 一直到远处山上（~150）。近处只在屋后（不挡镜头、也不跑出画面），80 以外才允许去两侧；远行概率 25%（用户说恐龙老看不见）。远林里的树和屋后林地都进 `TREES`（`addTree`/`treeHit` 网格查询）；远林沿 `TRAILS` 留了 5 条朝山的林间小路。远行 `newGoal()`：小路入口 → 林中 → 山坡，逛几圈再原路回来（`this.out` 记着走哪条路）。山丘是余弦剖面的馒头形（`hillGeo`），`hillY()` 给高度，恐龙贴坡走并按坡度俯仰（root 的 rotation.order='YXZ'），坡度 >0.6 不去。进山的腕龙不探头。
- 鸭子：`OUT.floaties` 里每只是一个状态对象（`m` 是 Group，狗追鸭子用 `m.position`），每帧 `duckUpdate()`。湖里 swim / dabble 扎猛子 / preen 理毛 / 排队游（`DUCK.parade`，后面的跟前一只）/ 抢面包屑 `CRUMBS` / 躲狗 flee / 夜里 sleep；手型模式能拎（`holdingDuck`，范围同拎宠物：院子+湖，不进屋、不去屋后），松手 fall 扑腾落下，落岸上 walk 摇摆走回湖里。点鸭子撸 `duckPat`、喂食模式点鸭子 `duckFeed`、点湖面 `throwBread`。鸭子有个看不见的大点击球（太小点不中）。
- 拎起来拖：鼠标始终“捏着”按下时点中的那一点（`holdStart` 记相对位置，`holdAt` 按落脚处高度换平面算），小家伙悬在落点正上方 `HOLD_UP`，松手落在 `dragPoint`；没移动就原样放回。不要再拿“悬空高度的平面”去算 x/z，那样会落得靠前。鸭子共用同一套。
- 宠物说话：`say(kind)` / `sayRaw(t,now)`。`SAY_NOW` 里的（撸、拎、喂零食、拍照等主人互动）马上说；其余自言自语走 `chatOk()` 限流：每只 25~50 秒一句、同时最多 2 个气泡、两句之间至少 4 秒。用户嫌气泡太多太大，别再放开。
- 布景（工具栏第 5 个模式，快捷键 5）：`DECOR_KINDS` 定义摆件（路灯/长椅/花丛/灌木/小树/木栅栏/狗屋/信箱，`build(g,R)` 用种子随机，保证同步后长得一样），`decorAdd/decorMove/decorRemove`，每个摆件把 `obs` 圆加进 `OUT.obst`（宠物会绕开）。原来写死的 4 盏路灯和池边长椅现在是 `DECOR_DEFAULT`。存档字段 `decor`，`applyRemote` 有变化就 `decorLoad`。夜里路灯地面暖光是 `decorGlowMat`（在 `applyLight` 里调亮度）。新增摆件记得 ICONS 里加图标。
- **池塘形状随便改**（可以有好几片水、水里可以有岛）：`POND.phi` 是整个院子 0.25 米一格的「离岸线多远」（负 = 水里），`K = 1+phi/7.8`（1 = 岸线，越小越深，岸上 >1）。JS 取 `lakeK(x,z)`，着色器取 `POND.glsl` 的 `lkAt(p)`，两边同一张图。湖盆、水面、地面岸沙、积雪、结冰、波纹、倒影范围全按 K 画。要位置用 `lakePick(片, k)` / `lakeAny` / `lakeTo(x,z,k)`（挪到某个 K 上）/ `lakeMid`，**别假设只有一片水、也别用「湖心 + 方向」**（`lakeAt` 只在搭默认场景时用）。
- `POND.apply(false, box)` 边挖边更新，`apply(true)` 收尾时重新分片：`POND.comps`（每片水：`id/nodes/dk` 最深处`/area`）、`POND.isles`、`POND.rim`（能上下水的岸点）、`POND.big`。动物：`LAND` 把陆地分块（岛和大院子不连），`stranded()` / `crossOver()` 让困在岛上的游回来；不挨水的小角落算在大院子里，否则狗会原地「跳水」。`navFree` 模式 2 = 只走水里，3 = 鸭子水陆都走（`duckVia`）。鸭子 `trek` 串门、`bask` 上岛晒太阳。
- 挖 / 填：布景里的 `dig` / `fill`，`pondTick` 沿鼠标走过的路 `PB.tr` 一点点推，`POND.brush` 改 `phi`，`POND.limits()` 算每格离禁挖的东西多远。`pondNear` 判断笔刷底下有没有活干，没有就还是转视角。`enough()` 保证留一片够大够深的水，不够就 `undo()`。`finish()` 清掉碎渣。原来的石头芦苇（网格 `userData.anc`，合并后按段记在 `ancR`，实例化的 `userData.ancI`）由 `follow` 挪到新岸线（太远就藏），新岸线上的由 `pondGrow()` 按固定种子长。存在 `FLAGS.pond`（`p0` = 默认，`p2:` = 压缩后的格子，约 1~2 KB，`p1:` 是旧格式、还能读），坏数据回默认。
- 池塘剖面：草地 `groundG` 在湖的位置真挖了洞，下面是湖盆 `OUT.bed`（深度表 `BED` / `bedY(k)`，着色器 `bedD` 由同一张表生成），水面 `WATER_Y=GY-.09` 比岸低；湖里湖边的东西高度都从 `WATER_Y`/`bedY` 算，别再写死 `GY+…`。水底有石子、水草（`userData.bed` 的实例化物件）和 6 条锦鲤 `LIFE.koi`。石头成堆（`CL` 角度）不要均匀围一圈，荷叶 / 芦苇成丛，`PIER_A` 方向有小木栈桥。自己拼的环形网格注意三角形朝上（顺序 A,A+1,B），反了会被剔除看不见。
- 后期 `POST`（tick 里用 `POST.render()` 代替 `renderer.render`，拍照也是）：场景先渲到 MSAA HalfFloat 目标（带模板，恐龙投影要用）→ 高光提取 + 1/4 分辨率模糊做辉光 →（移轴 `POST.tilt` 默认关：用户说模糊看着晕，别再打开）→ 合成里做色调映射、轻微对比/饱和/暖色、暗角。画布是透明的（天空是 CSS），全程按预乘 alpha 处理，别换成 three 自带的 UnrealBloomPass（会破坏透明）。`POST.on=false` 可对比。雾 `scene.fog` 按镜头到 `controls.target` 的距离 +45~+270 每帧算（拉远镜头时房子和恐龙不发白），颜色在 `updSky` 里跟天空（白天/晚霞/阴天/夜里）走。草地材质 onBeforeCompile 加了低频噪声深浅变化。
- 水面（用户嫌过"波纹假、没高度、不透明"，重做过）：① 起伏 = `POND_WAVES` 长波（JS `waveH` 和 GLSL `pondWave` 同一套数）+ `WSIM` 波纹模拟（波动方程，网格大小和范围跟着水面走，岸边反弹、互相叠加；`ripple()`/`wake()` 只是往里丢扰动，别再贴圆圈贴片）；鸭子、荷叶、宠物都跟着水面高度走。② 透明 = `renderBelow` 把湖那一段单独渲成 `OUT.rfRT`（颜色+深度，近远裁剪面夹住湖），水面着色器折射取样、按水深吸光、加水底光斑；折射点用 `bedD(vK)` 估，别拿屏幕深度推，近岸会裂。③ 明暗用放大过坡度的 `N2`，折射和倒影用真坡度 `N`。④ 流畅档不渲水下图，直接半透明。带深度贴图的画布改大小一律用 `resizeRT`，不然画布失效、水变不透明。后台标签页帧率很低，看波纹要手动 `WSIM.step` 再 `POST.render()` 当场截。
- 转视角时的水面：太阳高光只能用细碎闪光（高次 `pow` + 细噪声法线）加一层很淡的亮带，别用宽而亮的 `pow`，否则镜头正对反光时整片糊白；`reflEvery` 隔帧只在镜头没动时生效，镜头一动必须当帧重画倒影/水下图，否则拖影发抖。湖底起伏和颜色在靠近湖心处用 `mid(k)` 收平，不然会出星形褶子。
- 恐龙常待区 `home` 要在默认镜头画面里（腕龙 30~46、剑龙 22~40，离房子 40 以外身子就出画了）。
- 推送：**用户要求以后全部推到个人 GitHub**（跑 `scripts/push-github.sh`），公司 GitLab `origin` 不再默认推，用户明说才推。主仓库只有 `origin` 远程；个人公开 GitHub 仓库地址在本机 `pp.githubUrl`，**不要在主仓库加 github 远程**——公司 AI 追踪工具（dcc-ai-tracking）会在推送后把 `refs/notes/ai`（含公司邮箱）同步到刚推过的远程，脚本是在临时空仓库里推的，并会删掉远程的 notes。**推 GitHub 只能用 `scripts/push-github.sh`**：它把 master 复制成 `gh-main`、作者/提交者换成本机 `git config pp.githubName/pp.githubEmail` 的身份（公司邮箱绝不能出现在 GitHub 上），保留 `pp.githubKeep` 那个 GitHub 签名的初始提交，检查无残留后推 `gh-main:main`，推完复查远程只有 main。
- 野生动物 `WILD`（`updWild` 每帧）：青蛙在 `OUT.pads` 荷叶间跳 / 潜水、夜里呱呱叫；蜻蜓在湖上 dart / 点水 / 停 `OUT.reedTips`；松鼠在屋后近处几棵 `TREES` 间跑、爬树；锦鲤在 `LIFE.jump`。稀有访客 `VISITORS`（fox/deer/hedgehog，按时段 5~12 分钟抽一次，走 `ROUTES` 绕开房子、在湖边喝水，宠物靠近会跑，狗会叫）。天象：雨停后白天 70% 出彩虹（25% 双彩虹），彩虹按当前镜头摆在画面上方（`placeRainbow`，跟着镜头走，地面以下 discard）；晴朗深夜流星（流星雨日期更频繁），流星 depthTest 关掉画在林子上空。测试：`__cafe.startVisitor('fox')`、`startRainbow(true)`、`startMeteor()`。
- 图鉴 `DEX`（存档字段 `dex`，applyRemote 合并）：`takePhoto` 前 `dexSeen()` 看画面里有谁（按屏幕内 + 距离），照片存相册后 `dexRecord` 记 id；日记本第三个标签「图鉴」显示 15 种（`DEX_LIST`），没拍到的显示提示。
- 性能：启动后 `mergeStatic()` 把院子里（`OUT.meshes`）和屋里（`CAFE_TOP`）不会动的小物件按材质属性（`matKey`）合并成一次绘制，画面不变（绘制次数 ~2900→~930）；会动的要放进 skip（鸭子、`pompom`、`clockH/M`），夜里会变亮的材质放 `MAT_IDENT` 保持原对象。新加会动的室内 / 院子物件记得排除。
- 画质：用户要求**不要整体降画质、不要自动降级**，只在设置里手动选；**分辨率和画质分开设**。分辨率 `RES_PRESETS` 100%/75%/50%（`applyRes`，相对屏幕原生、上限 2 倍），存 `FLAGS.res`。画质 `Q_PRESETS` 流畅 / 均衡 / 高清（默认）/ 极致，`applyQuality(lv,save)` 调 MSAA、水面倒影（`uRefl` + 隔帧）、阴影贴图大小和隔帧更新、辉光；存在共享存档 `FLAGS.quality`（壁纸跟着变）+ 本机 localStorage，URL `?quality=low` 可临时覆盖。设置面板是状态条右边的齿轮 `#setBtn`。
- 极致画质：额外开 `GTAOPass` 环境光遮蔽（在 POST 里 `gtao.render(renderer,ra,rs)`，期间 `QUALITY.aoPass=true` 让水面别再渲倒影）、MSAA 8（`setMsaa()`：高分屏只用 4，像素够密看不出）、倒影 1.6 倍分辨率、辉光多一遍、`buildDenseGrass()` 7000 根随风摆的草（法线朝上，不然一根根发黑）。自己拼的网格要带 normal，不然 AO 会把它当成黑角（水面踩过这个坑）。
- 自动选面数 `LOD`（所有画质，用户要求"看不出区别才减"）：`lodUpdate(cam,h)` 在 `POST.render` 开头跑，按动物离镜头最近处的像素密度，从 meshoptimizer 算好的几级精简索引里选"最大偏差投到屏幕 < 0.3 像素"的最粗一级（0.5 会让耳尖明暗起棱，别放宽）。每级是共用顶点数据的另一个 BufferGeometry，换 `mesh.geometry`；`LOD.off=true` 可关掉做对比。库从 CDN 按需加载，失败就用原网格。毛层按 `makeShellMats` 里 `cov` 的规律关掉必定被丢弃或盖住的层，改 `cov` 或 `FUR_N` 要同步改 `lodSetPx`。档案特写 `renderPortrait` 用原网格。
- 静态物件也走 `LOD`（`lodStatics`，每 2 秒清点场景，新摆件、长大的菜自动纳入；`lodCan` 排除实例化、flatShading、透明、小于 400 面的）。它们用 `simplifyWithAttributes` 把法线计入误差，权重要大（2000）：只算形状偏差的话，圆角盒子的平面会借用圆角法线，橱柜、椅背整面发花。验证要用 `LOD.off` 冻住同一帧对比并放大看，只看整图看不出来。画面外的物件像素密度按 0.3 倍算。
- 流畅画质（低配电脑用；光降分辨率救不了，顶点、绘制次数、CPU 同样是瓶颈）：上面的标准放宽到 1.2 像素（用户要求任何档位都要越放大越细，别封顶），毛层中远距离只留 3 层、凑近恢复 10 层，锦鲤/青蛙/鸭子等不投影，`body.lowq` 去掉面板的 backdrop-filter。
- `mergeStatic`：只有颜色不同的材质会把颜色烤进顶点色合成一次绘制，所以**运行中要改颜色或会动的物件别交给它合并**（放进 `skip` 或 `MAT_IDENT`，或像菜地土壤那样在合并之后再加）。灭着的点光源在着色器里直接跳过。设置里的「显卡」一行用来判断浏览器有没有用上独显 / 硬件加速。
- 测性能要连续渲几十帧再 `readPixels` 一次算平均；单帧测会遇到显卡降频，读数忽高忽低。
- 极致的省法（5K 下一帧 90 → 约 52 ms）：遮蔽和降噪在半分辨率算（`aoK:.5`，`sizeAO`），法线和深度仍是全分辨率，`aoMix` 按深度贴边放大，别换成普通双线性，轮廓会糊；光柱在 1/4 分辨率算（`rayDiv:4`）。改这块要用同一瞬间新旧参数各渲一次逐像素比。
- 光柱强度：设置里的滑块，存 `FLAGS.rayK`（默认 .75，用户嫌 1 太强），`rayStrength()` 读，只在极致档显示。
- 光柱别让物体"发光"：用户嫌过"动物雾蒙蒙的像在发光"。光柱取的是"视线上晒到太阳的比例"，物体挡在前面视线变短，比例会比周围高，整个轮廓就泛白。所以视线往物体后面多走 `uPad` 8（再长树上会糊出云团），并按穿过空气的比例减淡（`thin`）。`hideFx` 要连 Sprite 一起藏，不然爱心、感叹号会被遮蔽算成灰方块。
- 软阴影 / 光柱（软影除「流畅」外都有，光柱只在「极致」）：① PCSS 替换了 `ShaderChunk.shadowmap_pars_fragment` 的 PCF 分支，有 `soft` 的档位把 `shadowMap.type` 切成 `PCFShadowMap`，采样数借 `sun.shadow.radius` 传（均衡 15 / 高清 22 / 极致 34），流畅仍是 PCFSoft；`SUN_EXT` 必须跟 `sun.shadow.camera` 的宽、高、深一致。② `TREEMAP`：树 + 恐龙（图层 7）沿 `LIGHT_DIR` 渲一张深度图，草地着色器用它画软影，这时隐藏平面投影（`OUT.treeShadows`、`shadowMesh`）。③ 光柱在 POST 里半分辨率沿视线采样太阳阴影贴图 + TREEMAP，合成时**只留比周围亮的部分**（减去大范围模糊），直接叠加会整屏一层奶雾；太阳低时最强，中午很弱，夜里没有。④ 渲 AO 时 `hideFx()` 先藏起半透明特效（彩虹、流星、玻璃等），不然会被当成实体。
- 宠物移动：`moveTo` 用 `navPath`（.5 格 A*，屋里看 `isFree`、院子看 `yardFree`）绕开家具；每帧碰撞和互推算完后调 `settle(dt)`：`gaitSp` = 朝前**实际**挪动的速度，腿的动画只能用它，别用 `speedNow`，否则顶着东西会原地踏步；走不动 .45 秒就 `unstick()` 侧让，连续几次不行就算到了或换个事做。恐龙的步态同理。改移动逻辑后用 `__cafe.simPets(dt,t)` 快进统计（改前 14.8% 的走路时间在原地踏步，改后 <0.1%）。目标点（门口、趴的地方）别压在障碍物上。
- 树影按物理来（用户要求）：半影宽度和深浅都由"挡光物沿光线离地多远"决定，树根深而锐、树冠浅而虚（草地着色器 `treeShade`，档位参数 `tree/treeMap/treeEvery`）；查挡光物的采样必须越靠中心越密且含中心点，不然细树干会漏掉。流畅档是平面投影，只做深浅渐变。`OUT.treeFoot` 是树脚那圈天光遮挡。
- 影子统一规律：`ppPCSS`（屋子、家具、宠物、石头、灌木、摆件）和 `treeShade`（树、恐龙）必须用同一套比例——虚化宽度 = 离地距离 × .062，约 10 个单位以上最浅；改一个要同时改另一个。脚下暗部共用 `OUT.treeFoot` 的材质：灌木、石头往 `OUT.foot` 里加，新摆件在 `decorMake` 的尺寸表里加一项。
- 性能优化原则（用户明确要求）：**不能影响画质**，只做结果一样的省法；省出来的预算可以拿去提画质。测性能要按 5K 屏（2560×1440 @2x）测，几个方案**交替轮流测**取中位数，顺序测会被负载波动骗。无损优化用同一帧 readPixels 逐像素比对，必须零差异。
- 已有的省法：树影烘成俯视图 `TREEMAP.front`（太阳转过 .15° 分 8 帧重烘，拖时间条先用 `quick`；恐龙单独 `drt`，草地只在 `uDino` 附近现算）；`SUNMASK` 让草地跳过附近没东西挡光的空地；点光源没亮 / 照不到就跳过（改了 `lights_fragment_begin`）；倒影只渲湖面在屏幕上那一块（`uCrop`）；屏幕画布不开抗锯齿和模板（都在 POST 离屏做）。
- 树的光（`treeLight`）：查 TREEMAP 深度图做树之间的遮挡，树冠底暗顶亮。

## 前院（菜园 / 野餐角 + 篝火 / 游乐场）
- 都是 `DECOR_KINDS` 里的普通摆件（`big:true`），能挪能删。功能点位一律用 `toWorld(it,x,z)` 从摆件坐标算，**不要写死世界坐标**。
- 存档最外层的 `dv` 是摆件版本：没有 `dv` 的存档来自旧版页面（会丢掉不认识的摆件），`applyRemote` 忽略它的布景，启动时 `decorMigrate` 补上。以后再加默认摆件就把 `dv` 加一。
- 菜地：`BEDS` 是四畦的位置（键名是历史遗留的地块 id，**不代表种的是什么**，作物用 `cropOf(k)`），`CROPS` 是六种作物的参数。存档 `FLAGS.garden[k]={c 作物,t 种下时间,b 额外天数,w 上次浇透,wd 上次除草,q 照料次数,rp 熟了提醒过}`，老存档缺的字段由 `gardenState()` 补上。`growthOf / moistOf / weedOf / giantOf` 都按真实时间现算；植株在 `growBed` 里按 `U.key` 变化才重拼。
- 菜园操作 `bedWater / bedWeed / bedHarvest / bedPlant / basketServe`，面板 `#farm`（`farmOpen / farmUI`）；壁纸没有面板，点菜地直接收或浇。菜筐存 `FLAGS.basket`。动画（水壶、飞进筐的菜、麻雀）在 `farmTick`。宠物侧：`weedBed`（狗除草，借 `dig` 状态）、`raidK / guard`（兔子偷吃被狗赶）。
- 跑障碍：`AG` 路线表 + `agility` 状态，不走寻路、不受 `OUT.obst` 阻挡；改器材位置要同时改 `AG`。
- 去某个点位待着用 `goSpot(pos,face,after,dur)`，围坐点在 `SEATS`。篝火 `FIRE`：天黑且没下雨雪才点。
- `sun.shadow.camera` 扩到 ±42/±35，`SUN_EXT` 和贴图大小（5120/2560）一起改的，三处要同步。
- 院子范围 `YARD` 扩大了，但 z<-9 只在 x>17 开放，屋后还是恐龙的地盘。
- **雨雪留痕**：`WX.snow / wet / pud`（0~1）由 `wxGround(秒,天气,大小)` 按真实时间推进并进存档；着色器共用 `WXU`（必须是类型数组，three 克隆 uniforms 时才不会断开引用）。材质加 `defines.WX_SURF` 就会落雪、淋湿，新做的室外物件调 `wxSurf(root)`；草地另有 `WX_GROUND`，有厚度的雪层是 `SNOWL`（高度在 JS 里按同一张噪声图算）。湖面结冰和雨圈在水面着色器的 `wxPond`。屋子范围内按世界坐标排除。看效果：`__cafe.FLAGS.wxSet={on:true,kind:'snow',k:1}` 后直接改 `__cafe.WX.snow`。
- 雨丝雪花的位置全在顶点着色器里算（`PRECIP_U`），别再改回 CPU 逐点更新。三种网格：`rainMesh`（水线）、`splashMesh`（落地水花）、`snowMesh`，都由 `precipMesh()` 生成；范围 `uW` 随镜头远近收放。片元里 `pow` / 开方的输入先夹到 0 以上，抗锯齿边缘的插值会越界，出 NaN 会被泛光糊成大片黑块。
- **雨**：雨丝要短、透明（用户嫌白线太长太假），长短 `ln` 和数量跟雨量走，夜里几乎看不见，只有屋子灯边（`uLamp`）被照亮。雨丝和水花不进池塘倒影（`OUT.rainMs`），下雨时倒影用 mipmap 糊开（水面着色器 `refT`）：以前倒影里的雨线和树影硬边一转视角就满湖闪。量闪烁要跟着水面固定点比前后帧，还得留意视角极限（方位角 -.3～1.75）。
- **湖深**：`BED` 是湖底剖面，湖心 3 米出头、岸边留浅滩（用户嫌水浅）；水的颜色按 `bedD` 越深越暗。锦鲤分深浅层，靠 `bedY` 垫着不钻泥。
- **积雪高度与玩雪**：`SNOWL.at(x,z)` 是某点雪面比 `GY` 高多少，院子里会动的东西落脚都要加上它（宠物走 `snowUp()`）。宠物状态 `snowDive`（一头扎进雪里，按头骨实际高度往下压）和 `burrow`（钻到雪底下拱着走），位移用 `diveY / diveP / diveR`，离开状态后自动归零。`SNOWFX` 管雪包、脚印和「下雪了叫宠物出门」。
- **流畅档 `cap:30`**：最多 30 帧，拖视角 / 拎东西时放开；`groundFixOne` 平时只算缓存的最低点（`gfL`），隔一阵才全身扫。每帧要写的 DOM 文字用 `setTxt`，没变就不写。
- **树的造型**：`TREEGEO.pine/ball/trunk(seed,far)` 生成单位大小的几何，顶点色只存明暗，色相由实例颜色给；法线是手工朝外的，树的材质强制用 `vNormal`，别开 flatShading。近处林子用细的（松 2 种、圆 3 种），远处一圈和投影、树影烘焙用简化版（`userData.lo`）。积雪厚度靠 `defines.WX_TREE`。枝叶抖动只能按位置算，按法线会裂缝。
- **踩出来的小路**：`WEAR`（.4 米一格的磨损图，`uWear` 贴图给草地着色器和极致档的草叶共用）。`traceTick` 里主端按宠物位移加，`fade(ms)` 每 10 分钟恢复一次（按比例 + 每天固定 .09，所以只有常走的地方成路）；存档是 `FLAGS.wear`（`w2:` 开头的压缩串），跟随者只读。调速度先用 `simPets` 量一遍分布，别拍脑袋。
- **兔子吃草**：状态 `graze`（`goGraze` → `goSpot` → 低头啃/挪一步/抬头，见 `case 'graze'`），`grazeOk()` 管天气和时间。啃掉的草记在 `WEAR.E`（和小路的 `G` 分开，贴图 r=小路、g=啃掉），`grow(ms,倍率)` 五小时长满；`grazeSpot()` 让大家认准一片（`FLAGS.grazeAt`），平均啃到 .6 才换。存档 `FLAGS.eat`（`e1:` 开头），恢复时间和小路共用 `FLAGS.wearT`。模拟 2.5 小时：半小时左右开始露泥，之后同时露着约 7～15 ㎡。
- **垫子的窝**：`FLAGS.nap[i]={m 分钟, by:{名字:分钟}}`，`napShape` 改垫芯顶点和顶点色；垫芯不能进 `mergeStatic`。
- **足迹图**：`FLAGS.trace={d,p:{名字:字符串}}`，一个字符一个位置；换日时 `traceFinish` 画成 1080×1440 存进相册，标题以 👣 开头（相册页会过滤掉，归「足迹」页）。相册上限 240 张（`server.py` 的 `MAX_PHOTOS` 和 `idbAll` 的裁剪要一致）。
- **院子里的事**：`SX / sxTick / sxClick / sxDecide / EGGS / LETTERS`。说明只写在 `docs/剧透.md`；**提交说明、README、界面文案、跟用户的对话里都不要说破**，用户想自己发现。
- **家风**：`HABITS`（每样习惯的 `ok` 能不能做、`go` 怎么做；`eat`/`sleep` 两样挂在吃饭和睡觉里）、`habDecide`（自己拿主意时犯毛病）、`habShow → habCopy → habLearn`（旁边的看见、跟做、学会）、`habTick/habFade`（生疏）。数据在 `p.hab / p.joined / p.elder`，随宠物存档走，只有主在改。加新习惯要三种动物都做得了，位置用 `habFree` 挑，别堵门口；调快慢用 `simPets` 加假时钟量，别拍脑袋。
- **工具提示 `#hint` 不常驻**：`hintShow` 每种工具每次打开页面只露一次，几秒后收起。用户明确不要常驻提示。

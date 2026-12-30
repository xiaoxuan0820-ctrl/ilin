# iLin · 家庭任务与零花钱（HarmonyOS / ArkTS）

家长或长辈发布任务 → 孩子领取并拍照提交 → 发布者验收 → 奖励自动入账。
双端界面：家长/长辈端（克制蓝白玻璃），孩子端「星际探险」主题（幼圆/快乐体、圆角更大）。

## 仓库结构

```
AppScope/                 应用级配置（bundleName: com.su.ilin）
entry/src/main/ets/pages/Index.ets   全部页面（单文件 @Entry 组件）
entry/src/main/resources/base/media/ 自绘 SVG 图标（home/star/wallet/family/calendar…）
```

## 已实现页面

- **任务首页**：指标条（待领取 / 进行中 / 待验收）、筛选胶囊、焦点卡（数字 hero「今天还能赚 ¥5.00」）、网格卡
- **任务详情**：状态 / 金额 / 发布人 / 规则 / 截止日期 / 凭证要求；孩子「领取任务」、家长「通过并记账」
- **日历**：2026-12 月视图（状态圆点、选中日蓝底）+ 当日任务面板
- **奖励统计**：余额 hero、金额分类条、收支记录
- **心愿**：进度条（已攒/目标）、达成徽标、＋许愿
- **家庭**：成员卡（当前身份）、统计、减弱透明度开关、儿童锁（长按 1.5 秒解锁家长设置）

## 构建

```bash
ohpm install --all
hvigorw assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
# 产物：entry/build/default/outputs/default/entry-default-unsigned.hap
```

签名需自备调试证书与 Profile（本仓库不含任何密钥/证书）。

## 迭代日志

| 版本 | 内容 |
|---|---|
| v4 | 基线：日历/统计/心愿/家庭页 + 5 项底栏 + 筛选修复（@Builder 传参）+ Scroll 短内容居中修复 + 6 条任务含 due |
| v5 / iter1 | 焦点卡数字 hero（46 号 Bold「今天还能赚」）+ 指标字阶 28 Bold + 主色弥散阴影 + 角色圆角（家长 22 / 孩子 28）+ 底栏玻璃 0.97+1px 内描边 + 「减弱透明度」开关 |
| v6 / iter2 | 孩子端网格卡去文字化（Progress Ring 圆环 + ≤6 字 + 金额）+ 颜色分层（蓝=导航/CTA/选中，橙黄=进行中，绿=待验收，珊瑚=已验收/到账/达成）+ 心愿达成徽标 |
| v7 / iter3 | 通过并记账按钮呼吸动画 + 入账成功横幅（珊瑚色）+ 儿童锁（长按 1.5 秒）+ 筛选胶囊 48vp 触控 + 长辈正文字号 17 |
| v8 / iter4 | 权限徽标（孩子/长辈/妈妈）+ 孩子端问候 Bold + 详情状态色 + 详情角色权限提示 detailHint |
| v9 / iter5 | 「拍照提交凭证」按钮（孩子端进行中任务）：active→review，打通 领取→提交→验收→入账 全闭环；清除「即将接入」占位 |
| v10 / iter6 | 验收后卡片点亮（3px 珊瑚描边 1.8s）+ 进奖励页余额数字滚动 + 入账横幅呼吸缩放 |
| v11 / iter7 | 连胜天数 streakDays()：首页「🔥 连续 N 天」胶囊 + 家庭页统计第 4 列「连胜天数」 |
| v12 / iter8 | 轻触感 vibrator：VIBRATE 权限 + haptic() 15ms，领取/提交/验收/切身份时触发 |
| v13 / iter9 | Preferences 持久化（ilin_store）：任务/角色/选中日保存与恢复 |
| v14 / iter10 | 发布任务页：名称/验收标准/分类/金额/截止日/需照片 Toggle → publishTask() 新建 open 任务并持久化；首页「＋ 发布」入口（仅成人） |
| v15 / iter11 | 许愿表单（名称 + 目标金额 ¥5/¥10/¥20/¥50 → addWish()）+ 心愿写入 Preferences（wishes_json），重启保留 |
| v16 / iter12 | 任务编辑/删除：详情页发布者本人可见「编辑 / 删除」；编辑复用发布表单预填（dueToDay/startEdit）、保存走 publishTask 的编辑分支；删除 removeTask() 并持久化 |
| v17 / iter13 | 对账单导出：奖励统计页「导出对账单」→ exportBill() 拼文本（余额/已入账明细/待验收）→ pasteboard 系统剪贴板复制 + toast |
| v18 / iter14 | 逾期标记：isOverdue()（due < 2026-12-18 且 open/active）；焦点卡「已逾期」、网格卡「逾期」红标、详情「已逾期，请尽快完成」；演示数据加 t7 洗自己的袜子(12-17)；首页底部留白 176→196 |
| v19 / iter15 | 架构拆分：新增 `entry/src/main/ets/model/Types.ets`（Task/Wish/Member 接口 + moneyOf + defaultTasks/defaultWishes/defaultMembers 工厂）；Index.ets 改为 import 引用（1350 行）；删除未使用的 simplePage |
| v20 / iter16 | 重置演示数据：家庭页新增「重置演示数据」行 → resetDemo() 恢复默认任务/心愿/角色/筛选/儿童锁并 saveStore + toast |
| v21 / iter17 | 深色主题：@State dark + bgPage()/bgCard()/bgTrack()/tPri() 主题函数；状态柔色底 stateSoft 深色变体；批量替换 42 处文字/26 处卡片/胶囊/圆底等；家庭页「深色模式」Toggle，dark 持久化到 Preferences，resetDemo 复位 |
| v22 / iter18 | 深色补丁：dockBg()/dockBorder()（玻璃 #F21A2233 / 实底 #161E2E 深色变体）；Divider 与筛选/表单边框深色；未选金额/心愿选项底色 bgCard() |
| v23 / iter19 | 任务重复：Task.repeat?（none/daily/weekly）；发布表单「重复」选项；详情显示「重复：每天/每周 · 验收后自动生成下一期」；patchStatus 在 review→done 时自动生成下一期（due+1/+7 天，nextDue()）；默认数据 t2/t5 每天重复 |
| v24 / iter20 | 心愿兑换扣款：Wish.redeemed?；earned()/redeemedTotal()/balance()=earned−redeemed；wishPct 已兑换固定 100；redeemWish(i) 检查攒够才可兑换（toast 未攒够）；心愿卡：已兑换绿标+删除线+绿条+「已兑换 · 已从余额扣除 ¥X」，「已达成」时出现「立即兑换」按钮；钱包 hero 文案加「累计 earned · 已兑换 redeemedTotal」 |
| v25 / iter21 | （已上机验证）奖励统计页「近 7 天入账」柱状图：trendDays()/trendSum()/trendMax()/trendH()/trendTotal()/trendText()；卡片位于「金额分类」与「收支记录」之间，7 天柱（最高 60vp）+ 每日金额 + 日期；有入账蓝柱、无入账轨道灰条；标题右侧「合计 ¥X」 |
| v26 / iter22 | （已上机验证）心愿兑换进收支记录：redeemedWishes() + redeemRow(i)（「心愿兑换 · 已从余额扣除」、右侧绿字「- ¥X」），追加在收支记录任务行之后；exportBill() 在「待验收」后加「—— 心愿兑换 ——」段（标题  -¥金额） |
| v27 / iter23 | 心愿删除：removeWish(i)（已兑换的心愿不允许删除，toast「已兑换的心愿不能删除」）；wishCard 底部行改为 Row，未兑换的右侧加红色「删除」按钮（已兑换不显示） |
| v28 / iter24 | 重复任务标记：featured 状态胶囊旁、成人网格卡顶部（需照片前）、孩子端圆环卡标题下 —— 对 repeat 非 none 的任务显示「每天 / 每周」小胶囊（蓝字浅蓝底，深色 #20304A） |
| v29 / iter25 | 任务搜索：@State query；homeView 加搜索框（占位「搜索任务标题…」）；visible() 按标题关键词过滤（与筛选胶囊叠加）；emptyText 显示「没有找到匹配…」；cycleRole/resetDemo 清空 query |
| v30 / iter26 | 细节打磨：任务清单数字徽章改用 visible().length（搜索/筛选后显示筛选结果数）；搜索框与「清除」按钮同行（query 非空时显示，点它 query=''） |
| v31 / iter27 | 首页「心愿已达成」提醒条：readyWishTitle() 找第一个未兑换且 wishPct≥100 的心愿；绿色横幅（深色 #1D3A2D）显示「心愿已达成：xxx」+绿底白字「去兑换 →」，点击跳心愿页；兑换后自动消失 |
| v32 / iter28 | 任务排序：visible() 一步过滤 + sort —— 未完成(done=0)优先，再按 due 升序（逾期最靠前）；焦点卡变为最该处理的任务 |
| v33 / iter29 | 架构：底部 dock 拆成独立 @Component `entry/src/main/ets/view/BottomDock.ets`（@Prop cur/role/glass/dark + onPick 回调）；Index.ets 删掉 navItem/bottomDock/navLabel/dockBg/dockBorder（1722→1688 行）；ForEach key 用 key+label，角色切换后「奖励/零花钱」文案能刷新 |
| v34 / iter30 | 应用图标更新：换成「蓝底黄星+蓝勾」softstar 图标（1024×1024），替换 AppScope 与 entry 两处 app_icon.png（含 ability icon / startWindowIcon） |
| v35 / iter30 | 日期动态化：新增 todayStr/addDays/monthTitle/monthShort/ymStr；日历改为当月自动排布（周一开头，offset 按 1 号星期算）+ 标题动态；isOverdue/todayOpenTotal 用今天；duePresets 改为 今天/明天/后天（dueLabel）+ formDue 改字符串日期；7 天趋势以今天为终点；exportBill 月份动态；defaultTasks 用 isoDay(±n) 相对日期 |
| v36 / iter31 | 真拍照提交凭证：`takeProof()` 先调 @kit.CameraKit cameraPicker 拍照（失败/取消则回退 @kit.MediaLibraryKit PhotoViewPicker 选图）；`copyToSandbox()` 用 CoreFileKit fileIo 复制到 `filesDir/proof_<ts>.jpg`；`setProof()` 写 Task.proof 并 active→review；详情页显示凭证照片（Image）。取消不提交（toast「未选择照片，凭证未提交」） |
| v37 / iter32 | 发布签名（上架用）：AGC 申请 iLin 发布证书 `ilin-release`（EC P-256，2026-12-29~2029-12-29）与发布 Profile `ilin-release-profile`（app_gallery / bundle com.su.ilin）；沙箱 keytool 生成发布密钥库 `ilin-release.p12`；`hvigorw assembleApp -p buildMode=release` → `ilin-default-unsigned.app`（281344 B）；`hap-sign-tool sign-app` 用发布证书/Profile 签出 `ilin-release-signed.app`（296062 B，sha256 64053e46…）；`verify-app` 输出 Verify success（证书链 Certificate #1 = Release，有效期至 2029-12-29）|
| v38 / iter33 | 上架整改（审核驳回 4 项处理 3 项）：① 首次启动隐私政策弹窗（`privacyAgreed` 存 preferences，同意后进入；不同意 terminateSelf；家庭页可再查看）；② 去掉预置演示数据（defaultTasks/defaultWishes 返回空，成员改通用称呼 长辈/家长/孩子，删 resetDemo 与「重置演示数据」入口，空态引导「＋ 发布」）；③ 家庭成员可编辑（编辑弹窗改称呼/身份说明 → `membersList` 持久化，home 称呼动态读取）；④ 版本 1.0.1（1000001）；release 签名为 ilin-release-signed-1.0.1.app（300808 B，verify 通过）|

## 设计依据

见 docs 目录或仓库外报告：竞品调研（小家积分 / 家务计划 / Greenlight / S'moresUp 等）与 UI 借鉴（Headspace / Things 3 / Duolingo / Monzo / 小日常 / 凯叔 / TDesign 等）。

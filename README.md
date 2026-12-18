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

## 设计依据

见 docs 目录或仓库外报告：竞品调研（小家积分 / 家务计划 / Greenlight / S'moresUp 等）与 UI 借鉴（Headspace / Things 3 / Duolingo / Monzo / 小日常 / 凯叔 / TDesign 等）。

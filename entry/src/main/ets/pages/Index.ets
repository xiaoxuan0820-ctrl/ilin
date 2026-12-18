import { promptAction } from '@kit.ArkUI';
import { vibrator } from '@kit.SensorServiceKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

interface Task {
  id: string;
  by: string;
  title: string;
  category: string;
  rule: string;
  cents: number;
  required: boolean;
  status: string;
  due: string;
}

interface Wish {
  id: string;
  title: string;
  target: number;
}

interface Member {
  key: string;
  name: string;
  desc: string;
  initial: string;
}

@Entry
@Component
struct Index {
  @State role: string = 'grandma';
  @State filter: string = 'all';
  @State view: string = 'home';
  @State currentId: string = '';
  @State tasks: Task[] = [
    { id: 't1', by: 'grandma', title: '整理书桌', category: '家务', rule: '把书放回书架，整理桌面，拍一张整理后的书桌照片，不用拍人。', cents: 500, required: true, status: 'open', due: '2026-12-18' },
    { id: 't2', by: 'grandma', title: '跳绳十分钟', category: '运动', rule: '完成运动后拍一张照片或写一句记录', cents: 300, required: false, status: 'active', due: '2026-12-18' },
    { id: 't3', by: 'grandma', title: '读课文十五分钟', category: '作业', rule: '读完语文课文，写下你最喜欢的一句', cents: 250, required: false, status: 'open', due: '2026-12-19' },
    { id: 't4', by: 'grandma', title: '给花浇水', category: '家务', rule: '给阳台的绿萝浇水，拍一张花盆的照片。', cents: 200, required: true, status: 'review', due: '2026-12-17' },
    { id: 't5', by: 'grandma', title: '倒垃圾', category: '家务', rule: '晚饭后把垃圾拿到楼下垃圾桶。', cents: 100, required: false, status: 'done', due: '2026-12-16' },
    { id: 't6', by: 'grandma', title: '叠被子', category: '家务', rule: '起床后把被子叠整齐。', cents: 50, required: false, status: 'done', due: '2026-12-15' }
  ];
  @State selectedDay: number = 18;
  @State reduceTransparency: boolean = false;
  @State breath: boolean = false;
  @State parentUnlocked: boolean = false;
  @State justDoneId: string = '';
  @State litId: string = '';
  @State rollBalance: number = 0;
  @State formTitle: string = '';
  @State formRule: string = '';
  @State formCat: string = '家务';
  @State formCents: number = 300;
  @State formRequired: boolean = false;
  @State formDue: number = 19;
  @State showWishForm: boolean = false;
  @State wishTitle: string = '';
  @State wishTarget: number = 1000;
  private timerId: number = -1;
  @State wishes: Wish[] = [
    { id: 'w1', title: '冰淇淋一支', target: 500 },
    { id: 'w2', title: '新绘本一本', target: 2500 },
    { id: 'w3', title: '乐高小套装', target: 6000 }
  ];

  haptic(): void {
    try {
      vibrator.startVibration({ type: 'time', duration: 15 }, { id: 0, usage: 'touch' }).catch(() => {
      });
    } catch (e) {
    }
  }

  async loadStore(): Promise<void> {
    try {
      let ctx = getContext(this) as common.UIAbilityContext;
      let pref = await preferences.getPreferences(ctx, 'ilin_store');
      let raw = await pref.get('tasks_json', '') as string;
      if (raw.length > 0) {
        let arr = JSON.parse(raw) as Task[];
        if (arr.length > 0) { this.tasks = arr; }
      }
      let r = await pref.get('role', '') as string;
      if (r.length > 0) { this.role = r; }
      let d = await pref.get('selected_day', 18) as number;
      if (d > 0 && d < 32) { this.selectedDay = d; }
      let wraw = await pref.get('wishes_json', '') as string;
      if (wraw.length > 0) {
        let warr = JSON.parse(wraw) as Wish[];
        if (warr.length > 0) { this.wishes = warr; }
      }
    } catch (e) {
    }
  }

  saveStore(): void {
    try {
      let ctx = getContext(this) as common.UIAbilityContext;
      preferences.getPreferences(ctx, 'ilin_store').then((pref: preferences.Preferences) => {
        pref.put('tasks_json', JSON.stringify(this.tasks));
        pref.put('role', this.role);
        pref.put('selected_day', this.selectedDay);
        pref.put('wishes_json', JSON.stringify(this.wishes));
        pref.flush();
      }).catch(() => {
      });
    } catch (e) {
    }
  }

  aboutToAppear(): void {
    this.timerId = setInterval(() => { this.breath = !this.breath; }, 900);
    this.loadStore();
  }

  aboutToDisappear(): void {
    clearInterval(this.timerId);
  }

  justDoneAmt(): number {
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === this.justDoneId) { return this.tasks[i].cents; }
    }
    return 0;
  }

  roleName(r: string): string {
    if (r === 'grandma') { return '奶奶'; }
    if (r === 'parent') { return '妈妈'; }
    return '小满';
  }

  byName(b: string): string {
    if (b === 'grandma') { return '奶奶'; }
    if (b === 'parent') { return '妈妈'; }
    return '小满';
  }

  stateText(s: string): string {
    if (s === 'open') { return '待领取'; }
    if (s === 'active') { return '进行中'; }
    if (s === 'review') { return '待验收'; }
    return '已验收';
  }

  money(c: number): string {
    return '¥' + (c / 100).toFixed(2);
  }

  catIcon(c: string): Resource {
    if (c === '作业') { return $r('app.media.ic_book'); }
    if (c === '运动') { return $r('app.media.ic_sport'); }
    return $r('app.media.ic_check');
  }

  scoped(): Task[] {
    let out: Task[] = [];
    for (let i = 0; i < this.tasks.length; i++) {
      let t: Task = this.tasks[i];
      if (this.role === 'child' || t.by === this.role) { out.push(t); }
    }
    return out;
  }

  visible(): Task[] {
    let list: Task[] = this.scoped();
    if (this.filter === 'all') { return list; }
    let out: Task[] = [];
    for (let i = 0; i < list.length; i++) {
      if (list[i].status === this.filter) { out.push(list[i]); }
    }
    return out;
  }

  countOf(s: string): number {
    let list: Task[] = this.scoped();
    let n = 0;
    for (let i = 0; i < list.length; i++) {
      if (list[i].status === s) { n++; }
    }
    return n;
  }

  filterKeys(): string[] {
    if (this.role === 'child') { return ['all', 'open', 'active', 'review', 'done']; }
    return ['all', 'review', 'active', 'done'];
  }

  filterLabel(k: string): string {
    if (k === 'all') { return '全部'; }
    if (k === 'open') { return this.role === 'child' ? '可领取' : '待领取'; }
    return this.stateText(k);
  }

  firstVisible(): Task {
    let v: Task[] = this.visible();
    if (v.length > 0) { return v[0]; }
    return { id: '', by: '', title: '', category: '', rule: '', cents: 0, required: false, status: 'open', due: '' };
  }

  restVisible(): Task[] {
    let v: Task[] = this.visible();
    if (v.length <= 1) { return []; }
    return v.slice(1);
  }

  cur(): Task {
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === this.currentId) { return this.tasks[i]; }
    }
    return { id: '', by: '', title: '', category: '', rule: '', cents: 0, required: false, status: 'open', due: '' };
  }

  patchStatus(id: string, from: string, to: string): void {
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === id && this.tasks[i].status === from) {
        this.tasks[i].status = to;
      }
    }
    this.tasks = this.tasks.slice();
    this.saveStore();
  }

  cycleRole(): void {
    if (this.role === 'grandma') { this.role = 'parent'; }
    else if (this.role === 'parent') { this.role = 'child'; }
    else { this.role = 'grandma'; }
    this.filter = 'all';
    this.view = 'home';
    this.haptic();
    this.saveStore();
  }

  permText(): string {
    if (this.role === 'child') { return '孩子 · 可领取 / 交凭证'; }
    if (this.role === 'grandma') { return '长辈 · 可发布 / 验收'; }
    return '妈妈 · 可发布 / 验收';
  }

  detailHint(): string {
    if (this.role === 'child') {
      if (this.cur().status === 'open') { return '点下方按钮领取，完成后拍照提交'; }
      if (this.cur().status === 'active') { return '已领取 · 完成后拍照提交凭证'; }
      if (this.cur().status === 'review') { return '已提交，等待大人验收'; }
      return '已验收，奖励已入账';
    }
    if (this.cur().status === 'open') { return '等孩子领取'; }
    if (this.cur().status === 'active') { return '孩子进行中，等他提交凭证'; }
    if (this.cur().status === 'review') { return '已提交凭证 · 你验收后自动入账'; }
    return '已验收，奖励已入账';
  }

  navLabel(v: string): string {
    if (v === 'home') { return '任务'; }
    if (v === 'calendar') { return '日历'; }
    if (v === 'wishes') { return '心愿'; }
    if (v === 'wallet') { return this.role === 'child' ? '零花钱' : '奖励'; }
    return '家庭';
  }

  weekNames(): string[] {
    return ['一', '二', '三', '四', '五', '六', '日'];
  }

  calCells(): number[] {
    let out: number[] = [0];
    for (let i = 1; i <= 31; i++) { out.push(i); }
    return out;
  }

  dayStr(d: number): string {
    return '2026-12-' + (d < 10 ? '0' : '') + String(d);
  }

  dotColor(d: number): string {
    let ds = this.dayStr(d);
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].due === ds) {
        if (this.tasks[i].status === 'open') { return '#4A8CFF'; }
        if (this.tasks[i].status === 'active') { return '#F5A623'; }
        if (this.tasks[i].status === 'review') { return '#2FA36B'; }
        return '#FF7A59';
      }
    }
    return '';
  }

  dayTasks(): Task[] {
    let out: Task[] = [];
    let ds = this.dayStr(this.selectedDay);
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].due === ds) { out.push(this.tasks[i]); }
    }
    return out;
  }

  todayOpenTotal(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'open' && this.tasks[i].due === '2026-12-18') { n += this.tasks[i].cents; }
    }
    return n;
  }

  cardRadius(): number {
    return this.role === 'child' ? 28 : 22;
  }

  shadowMain(): string {
    return this.role === 'child' ? '#332F6BE0' : '#262F6BE0';
  }

  stateColor(s: string): string {
    if (s === 'active') { return '#E8912D'; }
    if (s === 'review') { return '#2FA36B'; }
    if (s === 'done') { return '#FF7A59'; }
    return '#2F6BE0';
  }

  stateSoft(s: string): string {
    if (s === 'active') { return '#FFF1DC'; }
    if (s === 'review') { return '#E6F6EE'; }
    if (s === 'done') { return '#FFEDE6'; }
    return '#EAF1FF';
  }

  shortTitle(t: string): string {
    if (t.length > 6) { return t.substring(0, 6); }
    return t;
  }

  taskPct(s: string): number {
    if (s === 'active') { return 50; }
    if (s === 'review') { return 80; }
    if (s === 'done') { return 100; }
    return 0;
  }

  wishPresets(): number[] {
    return [500, 1000, 2000, 5000];
  }

  addWish(): void {
    if (this.wishTitle.length === 0) {
      promptAction.showToast({ message: '请先填写心愿名称' });
      return;
    }
    let w: Wish = { id: 'w' + String(Date.now()), title: this.wishTitle, target: this.wishTarget };
    this.wishes = this.wishes.concat([w]);
    this.wishTitle = '';
    this.showWishForm = false;
    this.haptic();
    this.saveStore();
    promptAction.showToast({ message: '已许愿：' + w.title });
  }

  amountPresets(): number[] {
    return [100, 200, 300, 500];
  }

  duePresets(): number[] {
    return [18, 19, 20];
  }

  publishTask(): void {
    if (this.formTitle.length === 0) {
      promptAction.showToast({ message: '请先填写任务名称' });
      return;
    }
    let nid = 't' + String(Date.now());
    let rule = this.formRule.length > 0 ? this.formRule : '按约定完成即可。';
    let nt: Task = { id: nid, by: this.role, title: this.formTitle, category: this.formCat, rule: rule, cents: this.formCents, required: this.formRequired, status: 'open', due: this.dayStr(this.formDue) };
    this.tasks = this.tasks.concat([nt]);
    this.formTitle = '';
    this.formRule = '';
    this.haptic();
    this.saveStore();
    promptAction.showToast({ message: '已发布：' + nt.title });
    this.view = 'home';
  }

  startRoll(): void {
    let target = this.balance();
    this.rollBalance = 0;
    let step = Math.max(1, Math.round(target / 20));
    let timer = setInterval(() => {
      if (this.rollBalance + step >= target) {
        this.rollBalance = target;
        clearInterval(timer);
      } else {
        this.rollBalance += step;
      }
    }, 30);
  }

  streakDays(): number {
    let started = false;
    let n = 0;
    for (let k = 0; k < 18; k++) {
      let ds = this.dayStr(18 - k);
      let found = false;
      for (let i = 0; i < this.tasks.length; i++) {
        if (this.tasks[i].status === 'done' && this.tasks[i].due === ds) { found = true; }
      }
      if (found) { started = true; n++; }
      else if (started) { break; }
    }
    return n;
  }

  balance(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done') { n += this.tasks[i].cents; }
    }
    return n;
  }

  doneCount(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done') { n++; }
    }
    return n;
  }

  catList(): string[] {
    return ['家务', '运动', '作业'];
  }

  catSum(c: string): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].category === c) { n += this.tasks[i].cents; }
    }
    return n;
  }

  catTotal(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) { n += this.tasks[i].cents; }
    return n;
  }

  catPct(c: string): string {
    let t = this.catTotal();
    if (t <= 0) { return '0%'; }
    let pc = Math.round(this.catSum(c) * 100 / t);
    if (pc < 4) { pc = 4; }
    return pc + '%';
  }

  catColor(c: string): string {
    if (c === '家务') { return '#4A8CFF'; }
    if (c === '运动') { return '#F5A623'; }
    return '#2FA36B';
  }

  records(): Task[] {
    let out: Task[] = [];
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done' || this.tasks[i].status === 'review') { out.push(this.tasks[i]); }
    }
    return out;
  }

  recAmt(i: number): string {
    let t = this.records()[i];
    if (t.status === 'done') { return '+ ' + this.money(t.cents); }
    return this.money(t.cents) + ' 待入账';
  }

  recColor(i: number): string {
    if (this.records()[i].status === 'done') { return '#FF7A59'; }
    return '#8E97AD';
  }

  wishPct(i: number): number {
    let t = this.wishes[i].target;
    if (t <= 0) { return 0; }
    let pc = Math.round(this.balance() * 100 / t);
    if (pc > 100) { return 100; }
    return pc;
  }

  members(): Member[] {
    return [
      { key: 'grandma', name: '奶奶', desc: '发布 · 验收', initial: '奶' },
      { key: 'parent', name: '妈妈', desc: '发布 · 验收', initial: '妈' },
      { key: 'child', name: '小满', desc: '领取 · 提交凭证', initial: '满' }
    ];
  }

  @Builder
  topBar() {
    Row() {
      Column() {
        Text(this.role === 'child' ? 'iLin · 星际探险' : 'iLin · 家庭任务')
          .fontSize(11).fontWeight(FontWeight.Bold).letterSpacing(1.5).fontColor('#98A1B8')
        Text(this.role === 'child' ? '你好，小满 👋' : '你好，' + this.roleName(this.role) + ' 👋')
          .fontSize(30).fontWeight(this.role === 'child' ? FontWeight.Bold : FontWeight.Medium).fontColor('#1C2437').margin({ top: 4 })
        Text(this.permText()).fontSize(10).fontWeight(FontWeight.Medium)
          .fontColor(this.role === 'child' ? '#2F6BE0' : '#2FA36B')
          .backgroundColor(this.role === 'child' ? '#EAF1FF' : '#E6F6EE')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99).margin({ top: 6 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: 8 }) {
        Button() {
          Image($r('app.media.ic_star')).width(20).height(20).fillColor('#1C2437')
        }
        .width(44).height(44).borderRadius(22).backgroundColor('#FFFFFF')
        .shadow({ radius: 14, color: '#262F6BE0', offsetY: 6 })
        .onClick(() => { this.view = 'wishes'; })

        Button() {
          Text(this.role === 'child' ? '满' : this.roleName(this.role).substring(0, 1))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#3158C8')
        }
        .width(44).height(44).borderRadius(22).backgroundColor('#DFE8FF')
        .shadow({ radius: 14, color: '#262F6BE0', offsetY: 6 })
        .onClick(() => { this.cycleRole(); })
      }
    }
    .width('100%').padding({ top: 24, bottom: 16 }).alignItems(VerticalAlign.Center)
  }

  @Builder
  metricsBar() {
    Row() {
      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_clipboard')).width(19).height(19)
        }
        .width(34).height(34).borderRadius(11).backgroundColor('#FFF4DC')

        Column() {
          Text(this.role === 'child' ? '可领取' : '待领取').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('open'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor('#1C2437').margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })

      Divider().vertical(true).height(28).color('#EDF0F7')

      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_clock')).width(19).height(19)
        }
        .width(34).height(34).borderRadius(11).backgroundColor('#E7F1FF')

        Column() {
          Text('进行中').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('active'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor('#1C2437').margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })

      Divider().vertical(true).height(28).color('#EDF0F7')

      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_medal')).width(19).height(19)
        }
        .width(34).height(34).borderRadius(11).backgroundColor('#E9F7EE')

        Column() {
          Text('待验收').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('review'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor('#1C2437').margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14, left: 4, right: 4 })
    .backgroundColor('#FFFFFF')
    .borderRadius(22)
    .shadow({ radius: 24, color: this.shadowMain(), offsetY: 8 })
  }

  @Builder
  chips() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(this.filterKeys(), (k: string) => {
          Button(this.filterLabel(k))
            .fontSize(13)
            .fontWeight(k === this.filter ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(k === this.filter ? '#2F6BE0' : '#1C2437')
            .backgroundColor(k === this.filter ? '#F7FAFF' : '#FFFFFF')
            .borderRadius(16)
            .border({ width: 1.5, color: k === this.filter ? '#8FB4FF' : '#FFFFFF' })
            .height(48)
            .padding({ left: 14, right: 14 })
            .shadow({ radius: 10, color: '#1E2F6BE0', offsetY: 4 })
            .onClick(() => { this.filter = k; })
        }, (k: string) => k)
      }
      .padding({ left: 1, right: 12, bottom: 6 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  featured() {
    Column() {
      Row() {
        Stack() {
          Image(this.catIcon(this.firstVisible().category)).width(24).height(24)
        }
        .width(46).height(46).borderRadius(23).backgroundColor('#FFFFFF')

        Blank()

        Text(this.firstVisible().required ? '需照片' : '照片可选').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#E4EEFF')
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Text(this.role === 'child' ? '今天完成就能拿' : '今天还能赚').fontSize(12).fontColor('#DCE8FF').margin({ top: 12 })
      Text(this.money(this.todayOpenTotal())).fontSize(46).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')

      Text(this.firstVisible().title).fontSize(18).fontWeight(FontWeight.Medium).fontColor('#FFFFFF').margin({ top: 8 })
      Text(this.firstVisible().rule).fontSize(12).fontColor('#DCE8FF').maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 })

      Row() {
        Text(this.money(this.firstVisible().cents)).fontSize(24).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
        Text(this.stateText(this.firstVisible().status)).fontSize(11).fontColor('#FFFFFF').backgroundColor('#38FFFFFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ left: 10 })
        Blank()
        Text('查看详情 →').fontSize(13).fontWeight(FontWeight.Medium).fontColor('#2F6BE0')
          .backgroundColor('#FFFFFF').padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
      }
      .width('100%').margin({ top: 14 }).alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(20)
    .borderRadius(this.cardRadius())
    .border({ width: this.litId === this.firstVisible().id ? 3 : 0, color: '#FF7A59' })
    .linearGradient({ angle: 160, colors: [['#4E9BFF', 0.0], ['#2F73F5', 0.55], ['#2864E8', 1.0]] })
    .shadow({ radius: 30, color: '#523186F5', offsetY: 16 })
    .onClick(() => { this.currentId = this.firstVisible().id; this.view = 'detail'; })
  }

  @Builder
  gridCard(idx: number) {
    if (this.role === 'child') {
      Column() {
        Progress({ value: this.taskPct(this.restVisible()[idx].status), total: 100, type: ProgressType.Ring })
          .width(56).height(56)
          .color(this.stateColor(this.restVisible()[idx].status))
          .style({ strokeWidth: 6 })
        Text(this.shortTitle(this.restVisible()[idx].title)).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 10 })
        Text(this.money(this.restVisible()[idx].cents)).fontSize(16).fontWeight(FontWeight.Bold).fontColor('#1C2437').margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Center)
      .width('47%')
      .padding(16)
      .margin({ bottom: 14 })
      .borderRadius(this.cardRadius())
      .border({ width: this.litId === this.restVisible()[idx].id ? 3 : 0, color: '#FF7A59' })
      .backgroundColor('#FFFFFF')
      .shadow({ radius: 20, color: this.shadowMain(), offsetY: 10 })
      .onClick(() => { this.currentId = this.restVisible()[idx].id; this.view = 'detail'; })
    } else {
      Column() {
        Row() {
          Stack() {
            Image(this.catIcon(this.restVisible()[idx].category)).width(20).height(20)
          }
          .width(42).height(42).borderRadius(21).backgroundColor('#EAF1FF')

          Blank()

          Text(this.restVisible()[idx].required ? '需照片' : '照片可选').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#8E97AD')
        }
        .width('100%').alignItems(VerticalAlign.Center)

        Text(this.restVisible()[idx].title).fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 12, bottom: 2 })
        Text(this.byName(this.restVisible()[idx].by) + ' · ' + this.restVisible()[idx].category).fontSize(12).fontColor('#8E97AD')

        Row() {
          Text(this.money(this.restVisible()[idx].cents)).fontSize(18).fontWeight(FontWeight.Medium).fontColor('#1C2437')
          Blank()
          Text(this.stateText(this.restVisible()[idx].status)).fontSize(11)
            .fontColor(this.stateColor(this.restVisible()[idx].status))
            .backgroundColor(this.stateSoft(this.restVisible()[idx].status))
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
        }
        .width('100%').margin({ top: 14 }).alignItems(VerticalAlign.Center)
      }
      .alignItems(HorizontalAlign.Start)
      .width('47%')
      .padding(16)
      .margin({ bottom: 14 })
      .borderRadius(this.cardRadius())
      .border({ width: this.litId === this.restVisible()[idx].id ? 3 : 0, color: '#FF7A59' })
      .backgroundColor('#FFFFFF')
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })
      .onClick(() => { this.currentId = this.restVisible()[idx].id; this.view = 'detail'; })
    }
  }

  emptyText(): string {
    if (this.scoped().length === 0) {
      if (this.role === 'parent') { return '妈妈还没有发布任务。'; }
      return '还没有任务。';
    }
    return '这个状态下还没有任务。';
  }

  @Builder
  homeView() {
    Column() {
      this.topBar()
      this.metricsBar()
      if (this.justDoneId !== '') {
        Row() {
          Text('✓ 奖励已入账').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#FF7A59')
          Blank()
          Text('+' + this.money(this.justDoneAmt())).fontSize(13).fontWeight(FontWeight.Bold).fontColor('#FF7A59')
        }
        .width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 }).borderRadius(16)
        .backgroundColor('#FFEDE6').margin({ top: 10 })
        .alignItems(VerticalAlign.Center)
        .scale({ x: this.breath ? 1.02 : 1, y: this.breath ? 1.02 : 1 })
        .animation({ duration: 800, curve: Curve.EaseInOut })
        .onClick(() => { this.justDoneId = ''; })
      }
      Column() {
        this.chips()
      }.margin({ top: 12 })

      Row() {
        Text(this.role === 'child' ? '我的任务' : '任务清单')
          .fontSize(20).fontWeight(FontWeight.Medium).fontColor('#1C2437')
        Text(String(this.scoped().length)).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          .backgroundColor('#4A8CFF').padding({ left: 7, right: 7, top: 3, bottom: 3 }).borderRadius(8).margin({ left: 8 })
        Blank()
        if (this.streakDays() > 0) {
          Text('🔥 连续 ' + String(this.streakDays()) + ' 天').fontSize(11).fontWeight(FontWeight.Medium)
            .fontColor('#FF7A59').backgroundColor('#FFEDE6')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
        }
        if (this.role !== 'child') {
          Text('＋ 发布').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#2F6BE0').backgroundColor('#EAF1FF')
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99).margin({ left: 8 })
            .onClick(() => { this.view = 'publish'; })
        }
      }
      .width('100%').alignItems(VerticalAlign.Center).margin({ top: 18, bottom: 12 })

      if (this.visible().length > 0) {
        this.featured()
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.restVisible(), (t: Task, idx: number) => {
            this.gridCard(idx)
          }, (t: Task) => t.id)
        }
        .width('100%').margin({ top: 14 })
      } else {
        Column() {
          Text(this.emptyText()).fontSize(14).fontColor('#8E97AD')
        }
        .width('100%').padding(24).borderRadius(24).backgroundColor('#FFFFFF')
      }

      Text('点右上角头像可切换角色（本机演示，不连接支付）').fontSize(11).fontColor('#9AA3B8').margin({ top: 18 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  detailView() {
    Column() {
      Row() {
        Text('‹ 返回任务').fontSize(15).fontColor('#2F6BE0').onClick(() => { this.view = 'home'; })
      }
      .width('100%').padding({ top: 20, bottom: 14 })

      Column() {
        Row() {
          Text(this.stateText(this.cur().status)).fontSize(12).fontColor(this.stateColor(this.cur().status)).backgroundColor(this.stateSoft(this.cur().status))
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
          Blank()
          Text(this.money(this.cur().cents)).fontSize(20).fontWeight(FontWeight.Medium).fontColor('#1C2437')
        }
        .width('100%').alignItems(VerticalAlign.Center)

        Text(this.cur().title).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 12 })
        Text(this.byName(this.cur().by) + ' 发布 · ' + this.cur().category)
          .fontSize(13).fontColor('#8E97AD').margin({ top: 4 })
        if (this.cur().due !== '') {
          Text('截止 ' + this.cur().due).fontSize(12).fontColor('#8E97AD').margin({ top: 3 })
        }
        Text(this.cur().rule).fontSize(this.role === 'grandma' ? 17 : 15).fontColor('#1C2437').margin({ top: 14 })
        Text(this.cur().required ? '需照片凭证' : '照片可选').fontSize(13).fontColor('#8E97AD').margin({ top: 10 })
        Text(this.detailHint()).fontSize(12).fontColor('#8E97AD').margin({ top: 8 })

        if (this.role === 'child' && this.cur().status === 'open') {
          Button('领取任务').width('100%').height(48).borderRadius(14)
            .backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 18 })
            .onClick(() => {
              this.patchStatus(this.currentId, 'open', 'active');
              this.haptic();
              promptAction.showToast({ message: '已领取任务' });
            })
        }
        if (this.role === 'child' && this.cur().status === 'active') {
          Button('拍照提交凭证').width('100%').height(48).borderRadius(14)
            .backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 18 })
            .onClick(() => {
              this.patchStatus(this.currentId, 'active', 'review');
              this.haptic();
              promptAction.showToast({ message: '已提交照片凭证，等待家长验收' });
            })
        }
        if (this.role !== 'child' && this.cur().status === 'review') {
          Button('通过并记账').width('100%').height(48).borderRadius(14)
            .backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 18 })
            .opacity(this.breath ? 1 : 0.72).animation({ duration: 800, curve: Curve.EaseInOut })
            .onClick(() => {
              this.patchStatus(this.currentId, 'review', 'done');
              this.justDoneId = this.currentId;
              this.litId = this.currentId;
              this.haptic();
              setTimeout(() => { this.litId = ''; }, 1800);
              promptAction.showToast({ message: '已验收，奖励已记账' });
            })
        }
      }
      .width('100%').alignItems(HorizontalAlign.Start).padding(20).borderRadius(24).backgroundColor('#FFFFFF')
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  publishView() {
    Column() {
      Row() {
        Text('‹ 返回').fontSize(15).fontColor('#2F6BE0').onClick(() => { this.view = 'home'; })
      }
      .width('100%').padding({ top: 20, bottom: 14 })

      Text('发布新任务').fontSize(26).fontWeight(FontWeight.Medium).fontColor('#1C2437')
      Text('由' + this.roleName(this.role) + '发布 · 验收通过后自动入账').fontSize(12).fontColor('#8E97AD').margin({ top: 4, bottom: 14 })

      TextInput({ placeholder: '任务名称（如：整理玩具）', text: this.formTitle })
        .height(48).borderRadius(14).backgroundColor('#FFFFFF')
        .onChange((v: string) => { this.formTitle = v; })

      TextInput({ placeholder: '验收标准（如：玩具归位后拍一张照片）', text: this.formRule })
        .height(48).borderRadius(14).backgroundColor('#FFFFFF').margin({ top: 10 })
        .onChange((v: string) => { this.formRule = v; })

      Text('分类').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.catList(), (c: string) => {
          Text(c).fontSize(13).fontColor(this.formCat === c ? '#2F6BE0' : '#1C2437')
            .backgroundColor(this.formCat === c ? '#EAF1FF' : '#FFFFFF')
            .border({ width: 1.5, color: this.formCat === c ? '#8FB4FF' : '#FFFFFF' })
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
            .onClick(() => { this.formCat = c; })
        }, (c: string) => c)
      }
      .width('100%').margin({ top: 8 })

      Text('奖励金额').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.amountPresets(), (c: number) => {
          Text(this.money(c)).fontSize(14).fontWeight(this.formCents === c ? FontWeight.Bold : FontWeight.Regular)
            .fontColor(this.formCents === c ? '#FFFFFF' : '#1C2437')
            .backgroundColor(this.formCents === c ? '#2F6BE0' : '#FFFFFF')
            .padding({ left: 16, right: 16, top: 10, bottom: 10 }).borderRadius(99)
            .onClick(() => { this.formCents = c; })
        }, (c: number) => String(c))
      }
      .width('100%').margin({ top: 8 })

      Text('截止日期').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.duePresets(), (d: number) => {
          Text(this.dayStr(d)).fontSize(13)
            .fontColor(this.formDue === d ? '#2F6BE0' : '#1C2437')
            .backgroundColor(this.formDue === d ? '#EAF1FF' : '#FFFFFF')
            .padding({ left: 12, right: 12, top: 9, bottom: 9 }).borderRadius(99)
            .onClick(() => { this.formDue = d; })
        }, (d: number) => String(d))
      }
      .width('100%').margin({ top: 8 })

      Row() {
        Column() {
          Text('需要拍照凭证').fontSize(14).fontColor('#1C2437')
          Text('孩子提交时需带照片').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.formRequired })
          .selectedColor('#2F6BE0')
          .onChange((isOn: boolean) => { this.formRequired = isOn; })
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor('#FFFFFF').margin({ top: 14 })
      .alignItems(VerticalAlign.Center)

      Button('发布任务').width('100%').height(48).borderRadius(14).backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 18 })
        .onClick(() => { this.publishTask(); })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  calendarView() {
    Column() {
      Text('日历').fontSize(30).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 24 })
      Text('2026 年 12 月 · 点日期看当天任务').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      Column() {
        Row() {
          ForEach(this.weekNames(), (w: string) => {
            Text(w).fontSize(11).fontColor('#98A1B8').fontWeight(FontWeight.Bold)
              .textAlign(TextAlign.Center).width('14.28%')
          }, (w: string) => w)
        }
        .width('100%').margin({ bottom: 6 })

        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.calCells(), (d: number) => {
            Column() {
              if (d === 0) {
                Text('').height(28)
              } else {
                Text(String(d))
                  .fontSize(14)
                  .fontWeight(this.selectedDay === d ? FontWeight.Bold : FontWeight.Regular)
                  .fontColor(this.selectedDay === d ? '#FFFFFF' : '#1C2437')
                  .height(28)
                if (this.dotColor(d) !== '') {
                  Circle().width(6).height(6).fill(this.dotColor(d))
                }
              }
            }
            .width('14.28%').height(52).justifyContent(FlexAlign.Center)
            .borderRadius(14)
            .backgroundColor(this.selectedDay === d ? '#2F6BE0' : '#00FFFFFF')
            .onClick(() => { if (d > 0) { this.selectedDay = d; this.saveStore(); } })
          }, (d: number) => String(d))
        }
        .width('100%')
      }
      .width('100%').padding(14).borderRadius(24).backgroundColor('#FFFFFF').margin({ top: 14 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Text('12 月 ' + String(this.selectedDay) + ' 日').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 18, bottom: 10 })
      if (this.dayTasks().length > 0) {
        ForEach(this.dayTasks(), (t: Task, i: number) => {
          this.dayCard(i)
        }, (t: Task) => t.id)
      } else {
        Column() {
          Text('这一天没有任务，休息一下～').fontSize(13).fontColor('#8E97AD')
        }
        .width('100%').padding(22).borderRadius(22).backgroundColor('#FFFFFF')
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  dayCard(i: number) {
    Row() {
      Column() {
        Text(this.dayTasks()[i].title).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#1C2437')
        Text(this.byName(this.dayTasks()[i].by) + ' · ' + this.dayTasks()[i].category).fontSize(11).fontColor('#8E97AD').margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Column() {
        Text(this.money(this.dayTasks()[i].cents)).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#1C2437')
        Text(this.stateText(this.dayTasks()[i].status)).fontSize(10).fontColor('#2F6BE0').margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%').padding(16).borderRadius(20).backgroundColor('#FFFFFF').margin({ bottom: 10 })
    .alignItems(VerticalAlign.Center)
    .shadow({ radius: 16, color: this.shadowMain(), offsetY: 6 })
    .onClick(() => { this.currentId = this.dayTasks()[i].id; this.view = 'detail'; })
  }

  @Builder
  walletView() {
    Column() {
      Text(this.role === 'child' ? '零花钱' : '奖励统计').fontSize(30).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 24 })
      Text('验收通过后自动入账').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      Column() {
        Text('当前余额').fontSize(13).fontColor('#DCE8FF')
        Text(this.money(this.rollBalance)).fontSize(44).fontWeight(FontWeight.Medium).fontColor('#FFFFFF').margin({ top: 4 }).animation({ duration: 120, curve: Curve.Linear })
        Text('已完成 ' + String(this.doneCount()) + ' 件 · 累计 ' + this.money(this.balance())).fontSize(12).fontColor('#DCE8FF').margin({ top: 6 })
      }
      .width('100%').alignItems(HorizontalAlign.Start).padding(22).borderRadius(26).margin({ top: 14 })
      .linearGradient({ angle: 160, colors: [['#4E9BFF', 0.0], ['#2F73F5', 0.55], ['#2864E8', 1.0]] })
      .shadow({ radius: 26, color: '#523186F5', offsetY: 14 })

      Text('金额分类').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 20, bottom: 4 })
      Column() {
        ForEach(this.catList(), (c: string) => {
          Row() {
            Text(c).fontSize(13).fontColor('#1C2437').width(42)
            Row() {
              Text('').width(this.catPct(c)).height(10).borderRadius(5).backgroundColor(this.catColor(c))
            }.layoutWeight(1).height(10).borderRadius(5).backgroundColor('#EEF2FA').margin({ left: 8, right: 10 })
            Text(this.money(this.catSum(c))).fontSize(12).fontColor('#6B7690').width(58).textAlign(TextAlign.End)
          }
          .width('100%').alignItems(VerticalAlign.Center).margin({ top: 10 })
        }, (c: string) => c)
      }
      .width('100%').padding(18).borderRadius(22).backgroundColor('#FFFFFF').margin({ top: 8 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Text('收支记录').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 20, bottom: 4 })
      ForEach(this.records(), (t: Task, i: number) => {
        this.recordRow(i)
      }, (t: Task) => t.id)
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  recordRow(i: number) {
    Row() {
      Column() {
        Text(this.records()[i].title).fontSize(14).fontColor('#1C2437')
        Text(this.stateText(this.records()[i].status) + ' · ' + this.byName(this.records()[i].by)).fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Text(this.recAmt(i)).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.recColor(i))
    }
    .width('100%').padding(14).borderRadius(18).backgroundColor('#FFFFFF').margin({ top: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  wishesView() {
    Column() {
      Text('心愿').fontSize(30).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 24 })
      Text('把攒下的零花钱，换成想要的心愿').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      ForEach(this.wishes, (w: Wish, i: number) => {
        this.wishCard(i)
      }, (w: Wish) => w.id)

      if (this.showWishForm) {
        Column() {
          TextInput({ placeholder: '想要什么心愿？（如：滑板车）', text: this.wishTitle })
            .height(46).borderRadius(14).backgroundColor('#F5F8FE')
            .onChange((v: string) => { this.wishTitle = v; })

          Text('目标金额').fontSize(12).fontColor('#8E97AD').margin({ top: 12, bottom: 6 })
          Row({ space: 8 }) {
            ForEach(this.wishPresets(), (c: number) => {
              Text(this.money(c)).fontSize(13).fontWeight(this.wishTarget === c ? FontWeight.Bold : FontWeight.Regular)
                .fontColor(this.wishTarget === c ? '#FFFFFF' : '#1C2437')
                .backgroundColor(this.wishTarget === c ? '#2F6BE0' : '#FFFFFF')
                .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
                .onClick(() => { this.wishTarget = c; })
            }, (c: number) => String(c))
          }
          .width('100%')

          Button('添加心愿').width('100%').height(46).borderRadius(14).backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 14 })
            .onClick(() => { this.addWish(); })
        }
        .width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(22).backgroundColor('#FFFFFF').margin({ top: 14 })
        .shadow({ radius: 20, color: this.shadowMain(), offsetY: 8 })
      }

      Button(this.showWishForm ? '收起' : '＋ 许个心愿').width('100%').height(48).borderRadius(14).backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 16 })
        .onClick(() => { this.showWishForm = !this.showWishForm; })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  wishCard(i: number) {
    Column() {
      Row() {
        Text(this.wishes[i].title).fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437')
        Blank()
        if (this.wishPct(i) >= 100) {
          Text('已达成').fontSize(11).fontColor('#FF7A59').backgroundColor('#FFEDE6')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ right: 8 })
        }
        Text(this.money(this.wishes[i].target)).fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1C2437')
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Start }) {
        Text('').width('100%').height(10).borderRadius(5).backgroundColor('#EEF2FA')
        Text('').width(String(this.wishPct(i)) + '%').height(10).borderRadius(5)
          .backgroundColor(this.wishPct(i) >= 100 ? '#FF7A59' : '#2F6BE0')
      }
      .width('100%').height(10).margin({ top: 12 })

      Text('已攒 ' + this.money(this.balance()) + ' / 目标 ' + this.money(this.wishes[i].target))
        .fontSize(11).fontColor('#8E97AD').margin({ top: 8 })
    }
    .width('100%').alignItems(HorizontalAlign.Start).padding(18).borderRadius(22).backgroundColor('#FFFFFF')
    .margin({ top: 12 })
    .shadow({ radius: 20, color: this.shadowMain(), offsetY: 8 })
  }

  @Builder
  familyView() {
    Column() {
      Text('家庭').fontSize(30).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 24 })
      Text('一个家，一起把小事做好').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      ForEach(this.members(), (m: Member) => {
        Row() {
          Text(m.initial).fontSize(16).fontWeight(FontWeight.Bold).fontColor('#3158C8')
            .width(40).height(40).borderRadius(20).backgroundColor('#DFE8FF').textAlign(TextAlign.Center)
          Column() {
            Text(m.name).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#1C2437')
            Text(m.desc).fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start).margin({ left: 12 }).layoutWeight(1)
          if (this.role === m.key) {
            Text('当前身份').fontSize(11).fontColor('#2F6BE0').backgroundColor('#EAF1FF')
              .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
          } else {
            Text('切换').fontSize(11).fontColor('#8E97AD')
          }
        }
        .width('100%').padding(14).borderRadius(20).backgroundColor('#FFFFFF').margin({ top: 10 })
        .alignItems(VerticalAlign.Center)
        .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })
        .onClick(() => { this.role = m.key; this.filter = 'all'; this.view = 'home'; this.saveStore(); })
      }, (m: Member) => m.key)

      Row() {
        Column() {
          Text(String(this.doneCount())).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#1C2437')
          Text('已完成').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(this.money(this.balance())).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#1C2437')
          Text('已兑现').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(String(this.countOf('review'))).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#1C2437')
          Text('待验收').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(String(this.streakDays())).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#FF7A59')
          Text('连胜天数').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
      }
      .width('100%').padding({ top: 16, bottom: 16 }).borderRadius(22).backgroundColor('#FFFFFF').margin({ top: 16 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Row() {
        Column() {
          Text('减弱透明度').fontSize(14).fontColor('#1C2437')
          Text('关闭毛玻璃，底栏改为纯色（无障碍）').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.reduceTransparency })
          .selectedColor('#2F6BE0')
          .onChange((isOn: boolean) => { this.reduceTransparency = isOn; })
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor('#FFFFFF').margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })

      Row() {
        Column() {
          Text('家长设置').fontSize(14).fontColor('#1C2437')
          Text(this.parentUnlocked ? '已解锁' : '长按 1.5 秒解锁（儿童锁）').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Text(this.parentUnlocked ? '🔓' : '🔒').fontSize(16)
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor('#FFFFFF').margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })
      .gesture(LongPressGesture({ repeat: false, duration: 1500 }).onAction(() => {
        this.parentUnlocked = true;
        promptAction.showToast({ message: '家长设置已解锁' });
      }))
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  simplePage(title: string, sub: string) {
    Column() {
      Text(title).fontSize(30).fontWeight(FontWeight.Medium).fontColor('#1C2437').margin({ top: 30 })
      Text(sub).fontSize(15).fontColor('#8E97AD').margin({ top: 8 })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  navItem(v: string, iconRes: Resource) {
    Column({ space: 2 }) {
      Image(iconRes).width(22).height(22).fillColor(this.view === v ? '#2F6BE0' : '#8E97AD')
      Text(this.navLabel(v)).fontSize(10).fontColor(this.view === v ? '#2F6BE0' : '#8E97AD')
        .fontWeight(this.view === v ? FontWeight.Medium : FontWeight.Regular)
    }
    .width(64).height(52).borderRadius(16).justifyContent(FlexAlign.Center)
    .backgroundColor(this.view === v ? '#E8F0FF' : '#00FFFFFF')
    .onClick(() => { this.view = v; if (v === 'wallet') { this.startRoll(); } })
  }

  @Builder
  bottomDock() {
    Row() {
      this.navItem('home', $r('app.media.ic_home'))
      this.navItem('calendar', $r('app.media.ic_calendar'))
      this.navItem('wishes', $r('app.media.ic_star'))
      this.navItem('wallet', $r('app.media.ic_wallet'))
      this.navItem('family', $r('app.media.ic_family'))
    }
    .width('90%').height(64).borderRadius(28)
    .backgroundColor(this.reduceTransparency ? '#FFFFFF' : '#F7FFFFFF')
    .border({ width: 1, color: this.reduceTransparency ? '#00FFFFFF' : '#59FFFFFF' })
    .justifyContent(FlexAlign.SpaceAround).alignItems(VerticalAlign.Center)
    .shadow({ radius: 24, color: '#3A2F6BE0', offsetY: 10 })
    .margin({ bottom: 16 })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Scroll() {
        Column() {
          if (this.view === 'home') {
            this.homeView()
          } else if (this.view === 'detail') {
            this.detailView()
          } else if (this.view === 'publish') {
            this.publishView()
          } else if (this.view === 'calendar') {
            this.calendarView()
          } else if (this.view === 'wishes') {
            this.wishesView()
          } else if (this.view === 'wallet') {
            this.walletView()
          } else {
            this.familyView()
          }
        }
        .width('100%').padding({ left: 20, right: 20, bottom: 176 }).alignItems(HorizontalAlign.Start)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      this.bottomDock()
    }
    .width('100%').height('100%').backgroundColor('#F2F5FC')
  }
}

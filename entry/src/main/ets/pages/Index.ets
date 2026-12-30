import { promptAction } from '@kit.ArkUI';
import { vibrator } from '@kit.SensorServiceKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { Task, Wish, Member, moneyOf, defaultTasks, defaultWishes, defaultMembers, PRIVACY_TEXT } from '../model/Types';
import { BottomDock } from '../view/BottomDock';
import { camera, cameraPicker } from '@kit.CameraKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct Index {
  @State role: string = 'parent';
  @State filter: string = 'all';
  @State view: string = 'home';
  @State currentId: string = '';
  @State tasks: Task[] = defaultTasks();
  @State selectedDay: number = new Date().getDate();
  @State dark: boolean = false;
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
  @State formDue: string = '';
  @State formRepeat: string = 'none';
  @State query: string = '';
  @State editId: string = '';
  @State showWishForm: boolean = false;
  @State wishTitle: string = '';
  @State wishTarget: number = 1000;
  private timerId: number = -1;
  @State wishes: Wish[] = defaultWishes();
  @State membersList: Member[] = defaultMembers();
  @State privacyAgreed: boolean = false;
  @State showPrivacy: boolean = false;
  @State editMemberKey: string = '';
  @State editMemberName: string = '';
  @State editMemberDesc: string = '';

  async takeProof(): Promise<void> {
    let uri: string = '';
    try {
      let ctx = getContext(this) as common.UIAbilityContext;
      let profile: cameraPicker.PickerProfile = { cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK };
      let res: cameraPicker.PickerResult = await cameraPicker.pick(ctx, [cameraPicker.PickerMediaType.PHOTO], profile);
      if (res.resultCode === 0 && res.resultUri !== undefined && res.resultUri.length > 0) {
        uri = res.resultUri;
      }
    } catch (e) {
      uri = '';
    }
    if (uri.length === 0) {
      try {
        let opts = new photoAccessHelper.PhotoSelectOptions();
        opts.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
        opts.maxSelectNumber = 1;
        let picker = new photoAccessHelper.PhotoViewPicker();
        let pres = await picker.select(opts);
        if (pres.photoUris.length > 0) { uri = pres.photoUris[0]; }
      } catch (e) {
        uri = '';
      }
    }
    if (uri.length === 0) {
      promptAction.showToast({ message: '未选择照片，凭证未提交' });
      return;
    }
    let saved: string = this.copyToSandbox(uri);
    this.setProof(saved.length > 0 ? saved : uri);
    this.haptic();
    promptAction.showToast({ message: '已提交照片凭证，等待家长验收' });
  }

  copyToSandbox(srcUri: string): string {
    try {
      let ctx = getContext(this) as common.UIAbilityContext;
      let src = fs.openSync(srcUri, fs.OpenMode.READ_ONLY);
      let dstPath = ctx.filesDir + '/proof_' + String(Date.now()) + '.jpg';
      let dst = fs.openSync(dstPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);
      fs.copyFileSync(src.fd, dst.fd);
      fs.closeSync(src);
      fs.closeSync(dst);
      return 'file://' + dstPath;
    } catch (e) {
      return '';
    }
  }

  setProof(p: string): void {
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === this.currentId) {
        this.tasks[i].proof = p;
        if (this.tasks[i].status === 'active') { this.tasks[i].status = 'review'; }
      }
    }
    this.tasks = this.tasks.slice();
    this.saveStore();
  }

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
      let d = await pref.get('selected_day', new Date().getDate()) as number;
      if (d > 0 && d < 32) { this.selectedDay = d; }
      let dk = await pref.get('dark', false) as boolean;
      this.dark = dk;
      let wraw = await pref.get('wishes_json', '') as string;
      if (wraw.length > 0) {
        let warr = JSON.parse(wraw) as Wish[];
        if (warr.length > 0) { this.wishes = warr; }
      }
      let mraw = await pref.get('members_json', '') as string;
      if (mraw.length > 0) {
        let marr = JSON.parse(mraw) as Member[];
        if (marr.length > 0) { this.membersList = marr; }
      }
      let pa = await pref.get('privacy_agreed', false) as boolean;
      this.privacyAgreed = pa;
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
        pref.put('members_json', JSON.stringify(this.membersList));
        pref.put('privacy_agreed', this.privacyAgreed);
        pref.put('dark', this.dark);
        pref.flush();
      }).catch(() => {
      });
    } catch (e) {
    }
  }

  aboutToAppear(): void {
    this.timerId = setInterval(() => { this.breath = !this.breath; }, 900);
    if (this.formDue === '') { this.formDue = this.addDays(0); }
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
    for (let i = 0; i < this.membersList.length; i++) {
      if (this.membersList[i].key === r) { return this.membersList[i].name; }
    }
    if (r === 'child') { return '孩子'; }
    return '家长';
  }

  byName(b: string): string {
    return this.roleName(b);
  }

  stateText(s: string): string {
    if (s === 'open') { return '待领取'; }
    if (s === 'active') { return '进行中'; }
    if (s === 'review') { return '待验收'; }
    return '已验收';
  }

  money(c: number): string {
    return moneyOf(c);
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
    let out: Task[] = [];
    let q: string = this.query.trim();
    for (let i = 0; i < list.length; i++) {
      if (this.filter !== 'all' && list[i].status !== this.filter) { continue; }
      if (q.length > 0 && list[i].title.indexOf(q) < 0) { continue; }
      out.push(list[i]);
    }
    out.sort((a: Task, b: Task): number => {
      let ad: number = a.status === 'done' ? 1 : 0;
      let bd: number = b.status === 'done' ? 1 : 0;
      if (ad !== bd) { return ad - bd; }
      if (a.due < b.due) { return -1; }
      if (a.due > b.due) { return 1; }
      return 0;
    });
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
    let spawn: Task | null = null;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === id && this.tasks[i].status === from) {
        this.tasks[i].status = to;
        if (to === 'done') {
          let rp = this.repeatOf(this.tasks[i]);
          if (rp === 'daily' || rp === 'weekly') {
            let step = rp === 'daily' ? 1 : 7;
            let src: Task = this.tasks[i];
            spawn = { id: 't' + String(Date.now()), by: src.by, title: src.title, category: src.category, rule: src.rule, cents: src.cents, required: src.required, status: 'open', due: this.nextDue(src.due, step), repeat: rp };
          }
        }
      }
    }
    if (spawn !== null) { this.tasks = this.tasks.concat([spawn]); }
    this.tasks = this.tasks.slice();
    this.saveStore();
  }

  cycleRole(): void {
    if (this.role === 'grandma') { this.role = 'parent'; }
    else if (this.role === 'parent') { this.role = 'child'; }
    else { this.role = 'grandma'; }
    this.filter = 'all';
    this.query = '';
    this.view = 'home';
    this.haptic();
    this.saveStore();
  }

  permText(): string {
    if (this.role === 'child') { return '孩子 · 可领取 / 交凭证'; }
    if (this.role === 'grandma') { return '长辈 · 可发布 / 验收'; }
    return '家长 · 可发布 / 验收';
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


  weekNames(): string[] {
    return ['一', '二', '三', '四', '五', '六', '日'];
  }

  todayStr(): string {
    let d = new Date();
    let m = d.getMonth() + 1;
    let dd = d.getDate();
    return String(d.getFullYear()) + '-' + (m < 10 ? '0' : '') + String(m) + '-' + (dd < 10 ? '0' : '') + String(dd);
  }

  addDays(n: number): string {
    let now = new Date();
    let dt = new Date(now.getFullYear(), now.getMonth(), now.getDate() + n);
    let m = dt.getMonth() + 1;
    let dd = dt.getDate();
    return String(dt.getFullYear()) + '-' + (m < 10 ? '0' : '') + String(m) + '-' + (dd < 10 ? '0' : '') + String(dd);
  }

  monthTitle(): string {
    let d = new Date();
    return String(d.getFullYear()) + ' 年 ' + String(d.getMonth() + 1) + ' 月';
  }

  monthShort(): string {
    return String(new Date().getMonth() + 1) + ' 月';
  }

  ymStr(): string {
    let d = new Date();
    let m = d.getMonth() + 1;
    return String(d.getFullYear()) + '-' + (m < 10 ? '0' : '') + String(m);
  }

  calCells(): number[] {
    let now = new Date();
    let first = new Date(now.getFullYear(), now.getMonth(), 1);
    let offset = (first.getDay() + 6) % 7;
    let days = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
    let out: number[] = [];
    for (let i = 0; i < offset; i++) { out.push(0); }
    for (let d = 1; d <= days; d++) { out.push(d); }
    return out;
  }

  dayStr(d: number): string {
    let now = new Date();
    let m = now.getMonth() + 1;
    return String(now.getFullYear()) + '-' + (m < 10 ? '0' : '') + String(m) + '-' + (d < 10 ? '0' : '') + String(d);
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

  isOverdue(t: Task): boolean {
    if (t.due === '') { return false; }
    if (t.status !== 'open' && t.status !== 'active') { return false; }
    return t.due < this.todayStr();
  }

  todayOpenTotal(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'open' && this.tasks[i].due === this.todayStr()) { n += this.tasks[i].cents; }
    }
    return n;
  }

  cardRadius(): number {
    return this.role === 'child' ? 28 : 22;
  }

  shadowMain(): string {
    return this.role === 'child' ? '#332F6BE0' : '#262F6BE0';
  }



  bgPage(): string {
    return this.dark ? '#0E1320' : '#F2F5FC';
  }

  bgCard(): string {
    return this.dark ? '#1A2233' : '#FFFFFF';
  }

  bgTrack(): string {
    return this.dark ? '#2A3448' : '#EEF2FA';
  }

  tPri(): string {
    return this.dark ? '#EAF0FF' : '#1C2437';
  }

  stateColor(s: string): string {
    if (s === 'active') { return '#E8912D'; }
    if (s === 'review') { return '#2FA36B'; }
    if (s === 'done') { return '#FF7A59'; }
    return '#2F6BE0';
  }

  stateSoft(s: string): string {
    if (s === 'active') { return this.dark ? '#3B2F1C' : '#FFF1DC'; }
    if (s === 'review') { return this.dark ? '#1D3A2D' : '#E6F6EE'; }
    if (s === 'done') { return this.dark ? '#3A2620' : '#FFEDE6'; }
    return this.dark ? '#20304A' : '#EAF1FF';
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

  redeemWish(i: number): void {
    if (i < 0 || i >= this.wishes.length) { return; }
    if (this.wishes[i].redeemed === true) { return; }
    if (this.wishPct(i) < 100) {
      promptAction.showToast({ message: '还没攒够，再努力一下' });
      return;
    }
    this.wishes[i].redeemed = true;
    this.wishes = this.wishes.slice();
    this.haptic();
    this.saveStore();
    promptAction.showToast({ message: '已兑换：' + this.wishes[i].title });
  }

  removeWish(i: number): void {
    if (i < 0 || i >= this.wishes.length) { return; }
    if (this.wishes[i].redeemed === true) {
      promptAction.showToast({ message: '已兑换的心愿不能删除' });
      return;
    }
    let out: Wish[] = [];
    for (let k = 0; k < this.wishes.length; k++) {
      if (k !== i) { out.push(this.wishes[k]); }
    }
    this.wishes = out;
    this.haptic();
    this.saveStore();
    promptAction.showToast({ message: '已删除心愿' });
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

  duePresets(): string[] {
    return [this.addDays(0), this.addDays(1), this.addDays(2)];
  }

  dueLabel(d: string): string {
    if (d === this.addDays(0)) { return '今天'; }
    if (d === this.addDays(1)) { return '明天'; }
    if (d === this.addDays(2)) { return '后天'; }
    return d.length >= 10 ? d.substring(5) : d;
  }

  repeatPresets(): string[] {
    return ['none', 'daily', 'weekly'];
  }

  repeatLabel(r: string): string {
    if (r === 'daily') { return '每天'; }
    if (r === 'weekly') { return '每周'; }
    return '不重复';
  }

  repeatOf(t: Task): string {
    if (t.repeat !== undefined && t.repeat.length > 0) { return t.repeat; }
    return 'none';
  }

  nextDue(due: string, days: number): string {
    let now = new Date();
    let y = now.getFullYear();
    let m = now.getMonth() + 1;
    let d = now.getDate();
    if (due.length >= 10) {
      y = parseInt(due.substring(0, 4));
      m = parseInt(due.substring(5, 7));
      d = parseInt(due.substring(8, 10));
    }
    let dt = new Date(y, m - 1, d + days);
    let mm = dt.getMonth() + 1;
    let dd = dt.getDate();
    return String(dt.getFullYear()) + '-' + (mm < 10 ? '0' : '') + String(mm) + '-' + (dd < 10 ? '0' : '') + String(dd);
  }

  startEdit(): void {
    let t = this.cur();
    if (t.id === '') { return; }
    this.editId = t.id;
    this.formTitle = t.title;
    this.formRule = t.rule;
    this.formCat = t.category;
    this.formCents = t.cents;
    this.formRequired = t.required;
    this.formDue = t.due;
    this.formRepeat = this.repeatOf(t);
    this.view = 'publish';
  }

  removeTask(): void {
    let out: Task[] = [];
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id !== this.currentId) { out.push(this.tasks[i]); }
    }
    this.tasks = out;
    this.haptic();
    this.saveStore();
    promptAction.showToast({ message: '已删除任务' });
    this.view = 'home';
  }

  exportBill(): void {
    let lines: string[] = [];
    lines.push('iLin 对账单 · ' + this.ymStr());
    lines.push('当前余额 ' + this.money(this.balance()) + ' · 已完成 ' + String(this.doneCount()) + ' 件');
    lines.push('—— 已入账 ——');
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done') {
        lines.push(this.tasks[i].due + '  ' + this.tasks[i].title + '  +' + this.money(this.tasks[i].cents));
      }
    }
    lines.push('—— 待验收 ——');
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'review') {
        lines.push(this.tasks[i].due + '  ' + this.tasks[i].title + '  ' + this.money(this.tasks[i].cents));
      }
    }
    let rws: Wish[] = this.redeemedWishes();
    if (rws.length > 0) {
      lines.push('—— 心愿兑换 ——');
      for (let i = 0; i < rws.length; i++) {
        lines.push(rws[i].title + '  -' + this.money(rws[i].target));
      }
    }
    let text = lines.join('\n');
    try {
      let data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      let board = pasteboard.getSystemPasteboard();
      board.setData(data).then(() => {
        promptAction.showToast({ message: '对账单已复制到剪贴板' });
      }).catch(() => {
        promptAction.showToast({ message: '复制失败' });
      });
    } catch (e) {
      promptAction.showToast({ message: '复制失败' });
    }
  }

  publishTask(): void {
    if (this.formTitle.length === 0) {
      promptAction.showToast({ message: '请先填写任务名称' });
      return;
    }
    let rule = this.formRule.length > 0 ? this.formRule : '按约定完成即可。';
    if (this.editId !== '') {
      for (let i = 0; i < this.tasks.length; i++) {
        if (this.tasks[i].id === this.editId) {
          let old: Task = this.tasks[i];
          this.tasks[i] = { id: old.id, by: old.by, title: this.formTitle, category: this.formCat, rule: rule, cents: this.formCents, required: this.formRequired, status: old.status, due: this.formDue, repeat: this.formRepeat };
        }
      }
      this.tasks = this.tasks.slice();
      this.editId = '';
      this.formTitle = '';
      this.formRule = '';
      this.formRepeat = 'none';
      this.haptic();
      this.saveStore();
      promptAction.showToast({ message: '已保存修改' });
      this.view = 'home';
      return;
    }
    let nid = 't' + String(Date.now());
    let nt: Task = { id: nid, by: this.role, title: this.formTitle, category: this.formCat, rule: rule, cents: this.formCents, required: this.formRequired, status: 'open', due: this.formDue, repeat: this.formRepeat };
    this.tasks = this.tasks.concat([nt]);
    this.formTitle = '';
    this.formRule = '';
    this.formRepeat = 'none';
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

  earned(): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done') { n += this.tasks[i].cents; }
    }
    return n;
  }

  redeemedTotal(): number {
    let n = 0;
    for (let i = 0; i < this.wishes.length; i++) {
      if (this.wishes[i].redeemed === true) { n += this.wishes[i].target; }
    }
    return n;
  }

  balance(): number {
    let b = this.earned() - this.redeemedTotal();
    return b < 0 ? 0 : b;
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

  trendDays(): string[] {
    let out: string[] = [];
    for (let i = 6; i >= 0; i--) {
      let now = new Date();
      let dt = new Date(now.getFullYear(), now.getMonth(), now.getDate() - i);
      let mm = dt.getMonth() + 1;
      let dd = dt.getDate();
      out.push(String(dt.getFullYear()) + '-' + (mm < 10 ? '0' : '') + String(mm) + '-' + (dd < 10 ? '0' : '') + String(dd));
    }
    return out;
  }

  trendSum(d: string): number {
    let n = 0;
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done' && this.tasks[i].due === d) { n += this.tasks[i].cents; }
    }
    return n;
  }

  trendMax(): number {
    let m = 100;
    let ds: string[] = this.trendDays();
    for (let i = 0; i < ds.length; i++) {
      let v = this.trendSum(ds[i]);
      if (v > m) { m = v; }
    }
    return m;
  }

  trendH(d: string): number {
    let v = this.trendSum(d);
    if (v <= 0) { return 6; }
    let h = Math.round(v * 60 / this.trendMax());
    return h < 8 ? 8 : h;
  }

  trendTotal(): number {
    let n = 0;
    let ds: string[] = this.trendDays();
    for (let i = 0; i < ds.length; i++) { n += this.trendSum(ds[i]); }
    return n;
  }

  trendText(c: number): string {
    if (c % 100 === 0) { return '¥' + String(c / 100); }
    return '¥' + (c / 100).toFixed(1);
  }

  records(): Task[] {
    let out: Task[] = [];
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].status === 'done' || this.tasks[i].status === 'review') { out.push(this.tasks[i]); }
    }
    return out;
  }

  redeemedWishes(): Wish[] {
    let out: Wish[] = [];
    for (let i = 0; i < this.wishes.length; i++) {
      if (this.wishes[i].redeemed === true) { out.push(this.wishes[i]); }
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

  readyWishTitle(): string {
    for (let i = 0; i < this.wishes.length; i++) {
      if (this.wishes[i].redeemed !== true && this.wishPct(i) >= 100) { return this.wishes[i].title; }
    }
    return '';
  }

  wishPct(i: number): number {
    if (this.wishes[i].redeemed === true) { return 100; }
    let t = this.wishes[i].target;
    if (t <= 0) { return 0; }
    let pc = Math.round(this.balance() * 100 / t);
    if (pc > 100) { return 100; }
    return pc;
  }

  members(): Member[] {
    return this.membersList;
  }

  startEditMember(m: Member): void {
    this.editMemberKey = m.key;
    this.editMemberName = m.name;
    this.editMemberDesc = m.desc;
  }

  saveEditMember(): void {
    let nm = this.editMemberName.trim();
    if (nm.length === 0) { promptAction.showToast({ message: '称呼不能为空' }); return; }
    let ds = this.editMemberDesc.trim();
    for (let i = 0; i < this.membersList.length; i++) {
      if (this.membersList[i].key === this.editMemberKey) {
        let old: Member = this.membersList[i];
        this.membersList[i] = { key: old.key, name: nm, desc: ds.length > 0 ? ds : old.desc, initial: nm.substring(0, 1) };
      }
    }
    this.membersList = this.membersList.slice();
    this.editMemberKey = '';
    this.saveStore();
    promptAction.showToast({ message: '已保存' });
  }

  @Builder
  topBar() {
    Row() {
      Column() {
        Text(this.role === 'child' ? 'iLin · 星际探险' : 'iLin · 家庭任务')
          .fontSize(11).fontWeight(FontWeight.Bold).letterSpacing(1.5).fontColor('#98A1B8')
        Text('你好，' + this.roleName(this.role) + ' 👋')
          .fontSize(30).fontWeight(this.role === 'child' ? FontWeight.Bold : FontWeight.Medium).fontColor(this.tPri()).margin({ top: 4 })
        Text(this.permText()).fontSize(10).fontWeight(FontWeight.Medium)
          .fontColor(this.role === 'child' ? '#2F6BE0' : '#2FA36B')
          .backgroundColor(this.role === 'child' ? (this.dark ? '#20304A' : '#EAF1FF') : (this.dark ? '#1D3A2D' : '#E6F6EE'))
          .padding({ left: 8, right: 8, top: 3, bottom: 3 }).borderRadius(99).margin({ top: 6 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: 8 }) {
        Button() {
          Image($r('app.media.ic_star')).width(20).height(20).fillColor(this.tPri())
        }
        .width(44).height(44).borderRadius(22).backgroundColor(this.bgCard())
        .shadow({ radius: 14, color: '#262F6BE0', offsetY: 6 })
        .onClick(() => { this.view = 'wishes'; })

        Button() {
          Text(this.roleName(this.role).substring(0, 1))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#3158C8')
        }
        .width(44).height(44).borderRadius(22).backgroundColor(this.dark ? '#2A3B5C' : '#DFE8FF')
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
        .width(34).height(34).borderRadius(11).backgroundColor(this.dark ? '#3B2F1C' : '#FFF4DC')

        Column() {
          Text(this.role === 'child' ? '可领取' : '待领取').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('open'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.tPri()).margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })

      Divider().vertical(true).height(28).color(this.dark ? '#2A3448' : '#EDF0F7')

      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_clock')).width(19).height(19)
        }
        .width(34).height(34).borderRadius(11).backgroundColor('#E7F1FF')

        Column() {
          Text('进行中').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('active'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.tPri()).margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })

      Divider().vertical(true).height(28).color(this.dark ? '#2A3448' : '#EDF0F7')

      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_medal')).width(19).height(19)
        }
        .width(34).height(34).borderRadius(11).backgroundColor('#E9F7EE')

        Column() {
          Text('待验收').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#98A1B8')
          Text(String(this.countOf('review'))).fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.tPri()).margin({ top: 1 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).padding({ left: 8, right: 8 })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14, left: 4, right: 4 })
    .backgroundColor(this.bgCard())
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
            .fontColor(k === this.filter ? '#2F6BE0' : this.tPri())
            .backgroundColor(k === this.filter ? (this.dark ? '#1F2C42' : '#F7FAFF') : this.bgCard())
            .borderRadius(16)
            .border({ width: 1.5, color: k === this.filter ? '#8FB4FF' : (this.dark ? '#2A3448' : '#FFFFFF') })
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
        if (this.repeatOf(this.firstVisible()) !== 'none') {
          Text(this.repeatLabel(this.repeatOf(this.firstVisible()))).fontSize(11).fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF').backgroundColor('#38FFFFFF')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ left: 6 })
        }
        if (this.isOverdue(this.firstVisible())) {
          Text('已逾期').fontSize(11).fontWeight(FontWeight.Medium).fontColor('#FFFFFF').backgroundColor('#E5484D')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ left: 6 })
        }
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
        Text(this.shortTitle(this.restVisible()[idx].title)).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 10 })
        if (this.repeatOf(this.restVisible()[idx]) !== 'none') {
          Text(this.repeatLabel(this.repeatOf(this.restVisible()[idx]))).fontSize(10).fontWeight(FontWeight.Medium)
            .fontColor('#2F6BE0').backgroundColor(this.dark ? '#20304A' : '#EAF1FF')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99).margin({ top: 4 })
        }
        if (this.isOverdue(this.restVisible()[idx])) {
          Text('已逾期').fontSize(10).fontColor('#FFFFFF').backgroundColor('#E5484D')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(99).margin({ top: 4 })
        }
        Text(this.money(this.restVisible()[idx].cents)).fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.tPri()).margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Center)
      .width('47%')
      .padding(16)
      .margin({ bottom: 14 })
      .borderRadius(this.cardRadius())
      .border({ width: this.litId === this.restVisible()[idx].id ? 3 : 0, color: '#FF7A59' })
      .backgroundColor(this.bgCard())
      .shadow({ radius: 20, color: this.shadowMain(), offsetY: 10 })
      .onClick(() => { this.currentId = this.restVisible()[idx].id; this.view = 'detail'; })
    } else {
      Column() {
        Row() {
          Stack() {
            Image(this.catIcon(this.restVisible()[idx].category)).width(20).height(20)
          }
          .width(42).height(42).borderRadius(21).backgroundColor(this.dark ? '#20304A' : '#EAF1FF')

          Blank()

          if (this.repeatOf(this.restVisible()[idx]) !== 'none') {
            Text(this.repeatLabel(this.repeatOf(this.restVisible()[idx]))).fontSize(10).fontWeight(FontWeight.Medium)
              .fontColor('#2F6BE0').backgroundColor(this.dark ? '#20304A' : '#EAF1FF')
              .padding({ left: 6, right: 6, top: 3, bottom: 3 }).borderRadius(99).margin({ right: 6 })
          }
                    Text(this.restVisible()[idx].required ? '需照片' : '照片可选').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#8E97AD')
        }
        .width('100%').alignItems(VerticalAlign.Center)

        Text(this.restVisible()[idx].title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri()).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 12, bottom: 2 })
        Text(this.byName(this.restVisible()[idx].by) + ' · ' + this.restVisible()[idx].category).fontSize(12).fontColor('#8E97AD')

        Row() {
          Text(this.money(this.restVisible()[idx].cents)).fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          Blank()
          Text(this.stateText(this.restVisible()[idx].status)).fontSize(11)
            .fontColor(this.stateColor(this.restVisible()[idx].status))
            .backgroundColor(this.stateSoft(this.restVisible()[idx].status))
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
          if (this.isOverdue(this.restVisible()[idx])) {
            Text('逾期').fontSize(10).fontColor('#FFFFFF').backgroundColor('#E5484D')
              .padding({ left: 6, right: 6, top: 3, bottom: 3 }).borderRadius(99).margin({ left: 4 })
          }
        }
        .width('100%').margin({ top: 14 }).alignItems(VerticalAlign.Center)
      }
      .alignItems(HorizontalAlign.Start)
      .width('47%')
      .padding(16)
      .margin({ bottom: 14 })
      .borderRadius(this.cardRadius())
      .border({ width: this.litId === this.restVisible()[idx].id ? 3 : 0, color: '#FF7A59' })
      .backgroundColor(this.bgCard())
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })
      .onClick(() => { this.currentId = this.restVisible()[idx].id; this.view = 'detail'; })
    }
  }

  emptyText(): string {
    if (this.query.trim().length > 0) { return '没有找到匹配「' + this.query.trim() + '」的任务。'; }
    if (this.scoped().length === 0) {
      if (this.role === 'child') { return '还没有可以领取的任务。'; }
      return '还没有任务。点右上角「＋ 发布」创建第一条家庭任务吧。';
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
      if (this.readyWishTitle().length > 0) {
        Row() {
          Text('心愿已达成：' + this.readyWishTitle()).fontSize(12).fontWeight(FontWeight.Medium).fontColor('#2FA36B')
          Blank()
          Text('去兑换 →').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            .backgroundColor('#2FA36B').padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99)
        }
        .width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 }).borderRadius(16)
        .backgroundColor(this.dark ? '#1D3A2D' : '#E6F6EE').margin({ top: 10 })
        .alignItems(VerticalAlign.Center)
        .onClick(() => { this.view = 'wishes'; })
      }

      Column() {
        this.chips()
      }.margin({ top: 12 })

      Row() {
        TextInput({ placeholder: '搜索任务标题…', text: this.query })
          .height(42).borderRadius(14).backgroundColor(this.bgCard())
          .layoutWeight(1)
          .onChange((v: string) => { this.query = v; })
        if (this.query.length > 0) {
          Text('清除').fontSize(13).fontColor('#2F6BE0')
            .padding({ left: 12, right: 4, top: 8, bottom: 8 })
            .onClick(() => { this.query = ''; })
        }
      }
      .width('100%').margin({ top: 10 }).alignItems(VerticalAlign.Center)

      Row() {
        Text(this.role === 'child' ? '我的任务' : '任务清单')
          .fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.tPri())
        Text(String(this.visible().length)).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          .backgroundColor('#4A8CFF').padding({ left: 7, right: 7, top: 3, bottom: 3 }).borderRadius(8).margin({ left: 8 })
        Blank()
        if (this.streakDays() > 0) {
          Text('🔥 连续 ' + String(this.streakDays()) + ' 天').fontSize(11).fontWeight(FontWeight.Medium)
            .fontColor('#FF7A59').backgroundColor('#FFEDE6')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
        }
        if (this.role !== 'child') {
          Text('＋ 发布').fontSize(12).fontWeight(FontWeight.Medium).fontColor('#2F6BE0').backgroundColor(this.dark ? '#20304A' : '#EAF1FF')
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(99).margin({ left: 8 })
            .onClick(() => { this.editId = ''; this.formTitle = ''; this.formRule = ''; this.view = 'publish'; })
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
        .width('100%').padding(24).borderRadius(24).backgroundColor(this.bgCard())
      }

      Text('点右上角头像可切换角色').fontSize(11).fontColor('#9AA3B8').margin({ top: 18 })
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
          Text(this.money(this.cur().cents)).fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.tPri())
        }
        .width('100%').alignItems(VerticalAlign.Center)

        Text(this.cur().title).fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 12 })
        Text(this.byName(this.cur().by) + ' 发布 · ' + this.cur().category)
          .fontSize(13).fontColor('#8E97AD').margin({ top: 4 })
        if (this.cur().due !== '') {
          Text('截止 ' + this.cur().due).fontSize(12).fontColor('#8E97AD').margin({ top: 3 })
        }
        if (this.repeatOf(this.cur()) !== 'none') {
          Text('重复：' + this.repeatLabel(this.repeatOf(this.cur())) + ' · 验收后自动生成下一期').fontSize(12).fontColor('#8E97AD').margin({ top: 3 })
        }
        if (this.isOverdue(this.cur())) {
          Text('已逾期，请尽快完成').fontSize(12).fontColor('#E5484D').margin({ top: 3 })
        }
        Text(this.cur().rule).fontSize(this.role === 'grandma' ? 17 : 15).fontColor(this.tPri()).margin({ top: 14 })
        Text(this.cur().required ? '需照片凭证' : '照片可选').fontSize(13).fontColor('#8E97AD').margin({ top: 10 })
        Text(this.detailHint()).fontSize(12).fontColor('#8E97AD').margin({ top: 8 })

        if (this.cur().proof !== undefined && this.cur().proof !== '') {
          Image(this.cur().proof).width('100%').height(180).borderRadius(14).objectFit(ImageFit.Cover).margin({ top: 10 })
        }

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
            .onClick(() => { this.takeProof(); })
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
        if (this.role !== 'child' && this.cur().by === this.role && this.cur().id !== '') {
          Row({ space: 10 }) {
            Button('编辑').layoutWeight(1).height(44).borderRadius(12)
              .backgroundColor(this.dark ? '#20304A' : '#EAF1FF').fontColor('#2F6BE0')
              .onClick(() => { this.startEdit(); })
            Button('删除').layoutWeight(1).height(44).borderRadius(12)
              .backgroundColor('#FFEDE6').fontColor('#FF7A59')
              .onClick(() => { this.removeTask(); })
          }
          .width('100%').margin({ top: 12 })
        }
      }
      .width('100%').alignItems(HorizontalAlign.Start).padding(20).borderRadius(24).backgroundColor(this.bgCard())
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

      Text(this.editId !== '' ? '编辑任务' : '发布新任务').fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.tPri())
      Text('由' + this.roleName(this.role) + '发布 · 验收通过后自动入账').fontSize(12).fontColor('#8E97AD').margin({ top: 4, bottom: 14 })

      TextInput({ placeholder: '任务名称（如：整理玩具）', text: this.formTitle })
        .height(48).borderRadius(14).backgroundColor(this.bgCard())
        .onChange((v: string) => { this.formTitle = v; })

      TextInput({ placeholder: '验收标准（如：玩具归位后拍一张照片）', text: this.formRule })
        .height(48).borderRadius(14).backgroundColor(this.bgCard()).margin({ top: 10 })
        .onChange((v: string) => { this.formRule = v; })

      Text('分类').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.catList(), (c: string) => {
          Text(c).fontSize(13).fontColor(this.formCat === c ? '#2F6BE0' : this.tPri())
            .backgroundColor(this.formCat === c ? (this.dark ? '#20304A' : '#EAF1FF') : this.bgCard())
            .border({ width: 1.5, color: this.formCat === c ? '#8FB4FF' : (this.dark ? '#2A3448' : '#FFFFFF') })
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
            .onClick(() => { this.formCat = c; })
        }, (c: string) => c)
      }
      .width('100%').margin({ top: 8 })

      Text('奖励金额').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.amountPresets(), (c: number) => {
          Text(this.money(c)).fontSize(14).fontWeight(this.formCents === c ? FontWeight.Bold : FontWeight.Regular)
            .fontColor(this.formCents === c ? '#FFFFFF' : this.tPri())
            .backgroundColor(this.formCents === c ? '#2F6BE0' : this.bgCard())
            .padding({ left: 16, right: 16, top: 10, bottom: 10 }).borderRadius(99)
            .onClick(() => { this.formCents = c; })
        }, (c: number) => String(c))
      }
      .width('100%').margin({ top: 8 })

      Text('截止日期').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.duePresets(), (d: string) => {
          Text(this.dueLabel(d)).fontSize(13)
            .fontColor(this.formDue === d ? '#2F6BE0' : this.tPri())
            .backgroundColor(this.formDue === d ? (this.dark ? '#20304A' : '#EAF1FF') : this.bgCard())
            .padding({ left: 12, right: 12, top: 9, bottom: 9 }).borderRadius(99)
            .onClick(() => { this.formDue = d; })
        }, (d: string) => d)
      }
      .width('100%').margin({ top: 8 })

      Text('重复').fontSize(13).fontColor('#8E97AD').margin({ top: 14 })
      Row({ space: 8 }) {
        ForEach(this.repeatPresets(), (r: string) => {
          Text(this.repeatLabel(r)).fontSize(13)
            .fontColor(this.formRepeat === r ? '#2F6BE0' : this.tPri())
            .backgroundColor(this.formRepeat === r ? (this.dark ? '#20304A' : '#EAF1FF') : this.bgCard())
            .border({ width: 1.5, color: this.formRepeat === r ? '#8FB4FF' : (this.dark ? '#2A3448' : '#FFFFFF') })
            .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
            .onClick(() => { this.formRepeat = r; })
        }, (r: string) => r)
      }
      .width('100%').margin({ top: 8 })

      Row() {
        Column() {
          Text('需要拍照凭证').fontSize(14).fontColor(this.tPri())
          Text('孩子提交时需带照片').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.formRequired })
          .selectedColor('#2F6BE0')
          .onChange((isOn: boolean) => { this.formRequired = isOn; })
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 14 })
      .alignItems(VerticalAlign.Center)

      Button(this.editId !== '' ? '保存修改' : '发布任务').width('100%').height(48).borderRadius(14).backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 18 })
        .onClick(() => { this.publishTask(); })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  calendarView() {
    Column() {
      Text('日历').fontSize(30).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 24 })
      Text(this.monthTitle() + ' · 点日期看当天任务').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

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
                  .fontColor(this.selectedDay === d ? '#FFFFFF' : this.tPri())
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
          }, (d: number, i: number) => String(i))
        }
        .width('100%')
      }
      .width('100%').padding(14).borderRadius(24).backgroundColor(this.bgCard()).margin({ top: 14 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Text(this.monthShort() + ' ' + String(this.selectedDay) + ' 日').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 18, bottom: 10 })
      if (this.dayTasks().length > 0) {
        ForEach(this.dayTasks(), (t: Task, i: number) => {
          this.dayCard(i)
        }, (t: Task) => t.id)
      } else {
        Column() {
          Text('这一天没有任务，休息一下～').fontSize(13).fontColor('#8E97AD')
        }
        .width('100%').padding(22).borderRadius(22).backgroundColor(this.bgCard())
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  dayCard(i: number) {
    Row() {
      Column() {
        Text(this.dayTasks()[i].title).fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.tPri())
        Text(this.byName(this.dayTasks()[i].by) + ' · ' + this.dayTasks()[i].category).fontSize(11).fontColor('#8E97AD').margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Column() {
        Text(this.money(this.dayTasks()[i].cents)).fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.tPri())
        Text(this.stateText(this.dayTasks()[i].status)).fontSize(10).fontColor('#2F6BE0').margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%').padding(16).borderRadius(20).backgroundColor(this.bgCard()).margin({ bottom: 10 })
    .alignItems(VerticalAlign.Center)
    .shadow({ radius: 16, color: this.shadowMain(), offsetY: 6 })
    .onClick(() => { this.currentId = this.dayTasks()[i].id; this.view = 'detail'; })
  }

  @Builder
  walletView() {
    Column() {
      Text(this.role === 'child' ? '零花钱' : '奖励统计').fontSize(30).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 24 })
      Text('验收通过后自动入账').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      Column() {
        Text('当前余额').fontSize(13).fontColor('#DCE8FF')
        Text(this.money(this.rollBalance)).fontSize(44).fontWeight(FontWeight.Medium).fontColor('#FFFFFF').margin({ top: 4 }).animation({ duration: 120, curve: Curve.Linear })
        Text('已完成 ' + String(this.doneCount()) + ' 件 · 累计 ' + this.money(this.earned()) + (this.redeemedTotal() > 0 ? ' · 已兑换 ' + this.money(this.redeemedTotal()) : '')).fontSize(12).fontColor('#DCE8FF').margin({ top: 6 })
      }
      .width('100%').alignItems(HorizontalAlign.Start).padding(22).borderRadius(26).margin({ top: 14 })
      .linearGradient({ angle: 160, colors: [['#4E9BFF', 0.0], ['#2F73F5', 0.55], ['#2864E8', 1.0]] })
      .shadow({ radius: 26, color: '#523186F5', offsetY: 14 })

      Text('金额分类').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 20, bottom: 4 })
      Column() {
        ForEach(this.catList(), (c: string) => {
          Row() {
            Text(c).fontSize(13).fontColor(this.tPri()).width(42)
            Row() {
              Text('').width(this.catPct(c)).height(10).borderRadius(5).backgroundColor(this.catColor(c))
            }.layoutWeight(1).height(10).borderRadius(5).backgroundColor(this.bgTrack()).margin({ left: 8, right: 10 })
            Text(this.money(this.catSum(c))).fontSize(12).fontColor('#6B7690').width(58).textAlign(TextAlign.End)
          }
          .width('100%').alignItems(VerticalAlign.Center).margin({ top: 10 })
        }, (c: string) => c)
      }
      .width('100%').padding(18).borderRadius(22).backgroundColor(this.bgCard()).margin({ top: 8 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Column() {
        Row() {
          Text('近 7 天入账').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          Blank()
          Text('合计 ' + this.money(this.trendTotal())).fontSize(12).fontColor('#8E97AD')
        }
        .width('100%').alignItems(VerticalAlign.Center)

        Row({ space: 4 }) {
          ForEach(this.trendDays(), (d: string) => {
            Column() {
              Text(this.trendSum(d) > 0 ? this.trendText(this.trendSum(d)) : '').fontSize(9).fontColor('#8E97AD')
              Text('').width(18).height(this.trendH(d)).borderRadius(6)
                .backgroundColor(this.trendSum(d) > 0 ? '#2F6BE0' : this.bgTrack())
                .margin({ top: 2, bottom: 4 })
              Text(d.substring(8, 10)).fontSize(10).fontColor('#98A1B8')
            }
            .layoutWeight(1).height(96)
            .justifyContent(FlexAlign.End).alignItems(HorizontalAlign.Center)
          }, (d: string) => d)
        }
        .width('100%').height(96).alignItems(VerticalAlign.Bottom).margin({ top: 10 })
      }
      .width('100%').padding(18).borderRadius(22).backgroundColor(this.bgCard()).margin({ top: 20 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Text('收支记录').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 20, bottom: 4 })
      ForEach(this.records(), (t: Task, i: number) => {
        this.recordRow(i)
      }, (t: Task) => t.id)

      ForEach(this.redeemedWishes(), (w: Wish, i: number) => {
        this.redeemRow(i)
      }, (w: Wish) => w.id)

      Button('导出对账单').width('100%').height(46).borderRadius(14)
        .backgroundColor(this.dark ? '#20304A' : '#EAF1FF').fontColor('#2F6BE0').margin({ top: 16 })
        .onClick(() => { this.exportBill(); })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  recordRow(i: number) {
    Row() {
      Column() {
        Text(this.records()[i].title).fontSize(14).fontColor(this.tPri())
        Text(this.stateText(this.records()[i].status) + ' · ' + this.byName(this.records()[i].by)).fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Text(this.recAmt(i)).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.recColor(i))
    }
    .width('100%').padding(14).borderRadius(18).backgroundColor(this.bgCard()).margin({ top: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  redeemRow(i: number) {
    Row() {
      Column() {
        Text(this.redeemedWishes()[i].title).fontSize(14).fontColor(this.tPri())
        Text('心愿兑换 · 已从余额扣除').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Text('- ' + this.money(this.redeemedWishes()[i].target)).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#2FA36B')
    }
    .width('100%').padding(14).borderRadius(18).backgroundColor(this.bgCard()).margin({ top: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  wishesView() {
    Column() {
      Text('心愿').fontSize(30).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 24 })
      Text('把攒下的零花钱，换成想要的心愿').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      ForEach(this.wishes, (w: Wish, i: number) => {
        this.wishCard(i)
      }, (w: Wish) => w.id)

      if (this.showWishForm) {
        Column() {
          TextInput({ placeholder: '想要什么心愿？（如：滑板车）', text: this.wishTitle })
            .height(46).borderRadius(14).backgroundColor(this.bgCard())
            .onChange((v: string) => { this.wishTitle = v; })

          Text('目标金额').fontSize(12).fontColor('#8E97AD').margin({ top: 12, bottom: 6 })
          Row({ space: 8 }) {
            ForEach(this.wishPresets(), (c: number) => {
              Text(this.money(c)).fontSize(13).fontWeight(this.wishTarget === c ? FontWeight.Bold : FontWeight.Regular)
                .fontColor(this.wishTarget === c ? '#FFFFFF' : this.tPri())
                .backgroundColor(this.wishTarget === c ? '#2F6BE0' : this.bgCard())
                .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(99)
                .onClick(() => { this.wishTarget = c; })
            }, (c: number) => String(c))
          }
          .width('100%')

          Button('添加心愿').width('100%').height(46).borderRadius(14).backgroundColor('#0066CC').fontColor('#FFFFFF').margin({ top: 14 })
            .onClick(() => { this.addWish(); })
        }
        .width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(22).backgroundColor(this.bgCard()).margin({ top: 14 })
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
        Text(this.wishes[i].title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          .decoration({ type: this.wishes[i].redeemed === true ? TextDecorationType.LineThrough : TextDecorationType.None })
        Blank()
        if (this.wishes[i].redeemed === true) {
          Text('已兑换').fontSize(11).fontColor('#2FA36B').backgroundColor(this.dark ? '#1D3A2D' : '#E6F6EE')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ right: 8 })
        } else if (this.wishPct(i) >= 100) {
          Text('已达成').fontSize(11).fontColor('#FF7A59').backgroundColor(this.dark ? '#3A2620' : '#FFEDE6')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99).margin({ right: 8 })
        }
        Text(this.money(this.wishes[i].target)).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.tPri())
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Start }) {
        Text('').width('100%').height(10).borderRadius(5).backgroundColor(this.bgTrack())
        Text('').width(String(this.wishPct(i)) + '%').height(10).borderRadius(5)
          .backgroundColor(this.wishes[i].redeemed === true ? '#2FA36B' : (this.wishPct(i) >= 100 ? '#FF7A59' : '#2F6BE0'))
      }
      .width('100%').height(10).margin({ top: 12 })

      Row() {
        Text(this.wishes[i].redeemed === true ? '已兑换 · 已从余额扣除 ' + this.money(this.wishes[i].target)
          : '已攒 ' + this.money(this.balance()) + ' / 目标 ' + this.money(this.wishes[i].target))
          .fontSize(11).fontColor('#8E97AD')
        Blank()
        if (this.wishes[i].redeemed !== true) {
          Text('删除').fontSize(12).fontColor('#FF7A59')
            .padding({ left: 10, right: 2, top: 4, bottom: 4 })
            .onClick(() => { this.removeWish(i); })
        }
      }
      .width('100%').alignItems(VerticalAlign.Center).margin({ top: 8 })

      if (this.wishes[i].redeemed !== true && this.wishPct(i) >= 100) {
        Button('立即兑换').width('100%').height(40).borderRadius(12)
          .backgroundColor('#0066CC').fontColor('#FFFFFF').fontSize(14).margin({ top: 12 })
          .onClick(() => { this.redeemWish(i); })
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start).padding(18).borderRadius(22).backgroundColor(this.bgCard())
    .margin({ top: 12 })
    .shadow({ radius: 20, color: this.shadowMain(), offsetY: 8 })
  }

  @Builder
  familyView() {
    Column() {
      Text('家庭').fontSize(30).fontWeight(FontWeight.Medium).fontColor(this.tPri()).margin({ top: 24 })
      Text('一个家，一起把小事做好').fontSize(13).fontColor('#8E97AD').margin({ top: 4 })

      ForEach(this.members(), (m: Member) => {
        Row() {
          Text(m.initial).fontSize(16).fontWeight(FontWeight.Bold).fontColor('#3158C8')
            .width(40).height(40).borderRadius(20).backgroundColor(this.dark ? '#2A3B5C' : '#DFE8FF').textAlign(TextAlign.Center)
          Column() {
            Text(m.name).fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.tPri())
            Text(m.desc).fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start).margin({ left: 12 }).layoutWeight(1)
          Text('编辑').fontSize(12).fontColor('#2F6BE0')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(99)
            .backgroundColor(this.dark ? '#20304A' : '#EAF1FF')
            .onClick(() => { this.startEditMember(m); })
          if (this.role === m.key) {
            Text('当前身份').fontSize(11).fontColor('#2F6BE0')
              .padding({ left: 8, right: 4, top: 4, bottom: 4 }).margin({ left: 6 })
          } else {
            Text('切换').fontSize(11).fontColor('#8E97AD').padding({ left: 8, right: 4, top: 4, bottom: 4 }).margin({ left: 6 })
              .onClick(() => { this.role = m.key; this.filter = 'all'; this.view = 'home'; this.saveStore(); })
          }
        }
        .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 10 })
        .alignItems(VerticalAlign.Center)
        .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })
      }, (m: Member) => m.key + '_' + m.name + '_' + m.desc)

      Row() {
        Column() {
          Text(String(this.doneCount())).fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          Text('已完成').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(this.money(this.balance())).fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          Text('已兑现').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(String(this.countOf('review'))).fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.tPri())
          Text('待验收').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
        Column() {
          Text(String(this.streakDays())).fontSize(26).fontWeight(FontWeight.Medium).fontColor('#FF7A59')
          Text('连胜天数').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .layoutWeight(1)
      }
      .width('100%').padding({ top: 16, bottom: 16 }).borderRadius(22).backgroundColor(this.bgCard()).margin({ top: 16 })
      .shadow({ radius: 22, color: this.shadowMain(), offsetY: 10 })

      Row() {
        Column() {
          Text('深色模式').fontSize(14).fontColor(this.tPri())
          Text('夜间使用更护眼').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.dark })
          .selectedColor('#2F6BE0')
          .onChange((isOn: boolean) => { this.dark = isOn; this.saveStore(); })
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })

      Row() {
        Column() {
          Text('减弱透明度').fontSize(14).fontColor(this.tPri())
          Text('关闭毛玻璃，底栏改为纯色（无障碍）').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.reduceTransparency })
          .selectedColor('#2F6BE0')
          .onChange((isOn: boolean) => { this.reduceTransparency = isOn; })
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })

      Row() {
        Column() {
          Text('家长设置').fontSize(14).fontColor(this.tPri())
          Text(this.parentUnlocked ? '已解锁' : '长按 1.5 秒解锁（儿童锁）').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Text(this.parentUnlocked ? '🔓' : '🔒').fontSize(16)
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })
      .gesture(LongPressGesture({ repeat: false, duration: 1500 }).onAction(() => {
        this.parentUnlocked = true;
        promptAction.showToast({ message: '家长设置已解锁' });
      }))

      Row() {
        Column() {
          Text('隐私政策').fontSize(14).fontColor(this.tPri())
          Text('查看 iLin 如何保护你和家人的信息').fontSize(11).fontColor('#8E97AD').margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Text('›').fontSize(18).fontColor('#8E97AD')
      }
      .width('100%').padding(14).borderRadius(20).backgroundColor(this.bgCard()).margin({ top: 12 })
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 18, color: this.shadowMain(), offsetY: 8 })
      .onClick(() => { this.showPrivacy = true; })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  editMemberDialog() {
    Column() {
      Column() {
        Text('编辑成员').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.tPri()).width('100%')
        Text('称呼').fontSize(12).fontColor('#8E97AD').margin({ top: 14, bottom: 6 }).width('100%')
        TextInput({ text: this.editMemberName, placeholder: '例如：妈妈、外婆、小明' })
          .height(44).borderRadius(12).onChange((v: string) => { this.editMemberName = v; })
        Text('身份说明').fontSize(12).fontColor('#8E97AD').margin({ top: 12, bottom: 6 }).width('100%')
        TextInput({ text: this.editMemberDesc, placeholder: '例如：发布 · 验收' })
          .height(44).borderRadius(12).onChange((v: string) => { this.editMemberDesc = v; })
        Row() {
          Button('取消').onClick(() => { this.editMemberKey = ''; })
            .backgroundColor(this.dark ? '#2A3B5C' : '#EAF1FF').fontColor('#2F6BE0').layoutWeight(1)
          Button('保存').onClick(() => { this.saveEditMember(); })
            .backgroundColor('#2F6BE0').fontColor('#FFFFFF').layoutWeight(1).margin({ left: 12 })
        }
        .width('100%').margin({ top: 18 })
      }
      .width('88%').padding(20).borderRadius(24).backgroundColor(this.bgCard()).alignItems(HorizontalAlign.Start)
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    .backgroundColor('#73000000')
  }

  @Builder
  privacyDialog() {
    Column() {
      Column() {
        Text('隐私政策').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.tPri()).width('100%')
        Scroll() {
          Text(PRIVACY_TEXT).fontSize(13).lineHeight(21).fontColor(this.tPri()).width('100%')
        }
        .width('100%').height(320).margin({ top: 12 }).scrollBar(BarState.Off)
        if (!this.privacyAgreed) {
          Text('请阅读并同意以上隐私政策后继续使用 iLin').fontSize(11).fontColor('#8E97AD').margin({ top: 10 }).width('100%')
          Row() {
            Button('不同意').onClick(() => {
              let ctx = getContext(this) as common.UIAbilityContext;
              ctx.terminateSelf();
            })
              .backgroundColor(this.dark ? '#2A3B5C' : '#EAF1FF').fontColor('#2F6BE0').layoutWeight(1)
            Button('同意并继续').onClick(() => {
              this.privacyAgreed = true;
              this.showPrivacy = false;
              this.saveStore();
            })
              .backgroundColor('#2F6BE0').fontColor('#FFFFFF').layoutWeight(1).margin({ left: 12 })
          }
          .width('100%').margin({ top: 14 })
        } else {
          Button('关闭').onClick(() => { this.showPrivacy = false; })
            .backgroundColor('#2F6BE0').fontColor('#FFFFFF').width('100%').margin({ top: 14 })
        }
      }
      .width('90%').padding(20).borderRadius(24).backgroundColor(this.bgCard()).alignItems(HorizontalAlign.Start)
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    .backgroundColor('#73000000')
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
        .width('100%').padding({ left: 20, right: 20, bottom: 196 }).alignItems(HorizontalAlign.Start)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      BottomDock({
        cur: this.view,
        role: this.role,
        glass: this.reduceTransparency,
        dark: this.dark,
        onPick: (k: string) => {
          this.view = k;
          if (k === 'wallet') { this.startRoll(); }
        }
      })
      if (this.editMemberKey !== '') { this.editMemberDialog() }
      if (!this.privacyAgreed || this.showPrivacy) { this.privacyDialog() }
    }
    .width('100%').height('100%').backgroundColor(this.bgPage())
  }
}

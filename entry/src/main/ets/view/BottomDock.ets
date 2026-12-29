export interface NavSpec {
  key: string;
  label: string;
  icon: Resource;
}

@Component
export struct BottomDock {
  @Prop cur: string = 'home';
  @Prop role: string = 'grandma';
  @Prop glass: boolean = false;
  @Prop dark: boolean = false;
  onPick: (key: string) => void = (key: string) => {};

  dockBg(): string {
    if (this.glass) { return this.dark ? '#161E2E' : '#FFFFFF'; }
    return this.dark ? '#F21A2233' : '#F7FFFFFF';
  }

  dockBorder(): string {
    if (this.dark) { return '#1AFFFFFF'; }
    return this.glass ? '#00FFFFFF' : '#59FFFFFF';
  }

  navItems(): NavSpec[] {
    return [
      { key: 'home', label: '任务', icon: $r('app.media.ic_home') },
      { key: 'calendar', label: '日历', icon: $r('app.media.ic_calendar') },
      { key: 'wishes', label: '心愿', icon: $r('app.media.ic_star') },
      { key: 'wallet', label: this.role === 'child' ? '零花钱' : '奖励', icon: $r('app.media.ic_wallet') },
      { key: 'family', label: '家庭', icon: $r('app.media.ic_family') }
    ];
  }

  build() {
    Row() {
      ForEach(this.navItems(), (it: NavSpec) => {
        Column({ space: 2 }) {
          Image(it.icon).width(22).height(22).fillColor(this.cur === it.key ? '#2F6BE0' : '#8E97AD')
          Text(it.label).fontSize(10).fontColor(this.cur === it.key ? '#2F6BE0' : '#8E97AD')
            .fontWeight(this.cur === it.key ? FontWeight.Medium : FontWeight.Regular)
        }
        .width(64).height(52).borderRadius(16).justifyContent(FlexAlign.Center)
        .backgroundColor(this.cur === it.key ? '#E8F0FF' : '#00FFFFFF')
        .onClick(() => { this.onPick(it.key); })
      }, (it: NavSpec) => it.key + '_' + it.label)
    }
    .width('90%').height(64).borderRadius(28)
    .backgroundColor(this.dockBg())
    .border({ width: 1, color: this.dockBorder() })
    .justifyContent(FlexAlign.SpaceAround).alignItems(VerticalAlign.Center)
    .shadow({ radius: 24, color: '#3A2F6BE0', offsetY: 10 })
    .margin({ bottom: 16 })
  }
}

export interface Task {
  id: string;
  by: string;
  title: string;
  category: string;
  rule: string;
  cents: number;
  required: boolean;
  status: string;
  due: string;
  repeat?: string;
  proof?: string;
}

export interface Wish {
  id: string;
  title: string;
  target: number;
  redeemed?: boolean;
}

export interface Member {
  key: string;
  name: string;
  desc: string;
  initial: string;
}

export function moneyOf(c: number): string {
  return '¥' + (c / 100).toFixed(2);
}

export function isoDay(offset: number): string {
  let now = new Date();
  let dt = new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset);
  let m = dt.getMonth() + 1;
  let d = dt.getDate();
  return String(dt.getFullYear()) + '-' + (m < 10 ? '0' : '') + String(m) + '-' + (d < 10 ? '0' : '') + String(d);
}

export function defaultTasks(): Task[] {
  return [
    { id: 't1', by: 'grandma', title: '整理书桌', category: '家务', rule: '把书放回书架，整理桌面，拍一张整理后的书桌照片，不用拍人。', cents: 500, required: true, status: 'open', due: isoDay(0) },
    { id: 't2', by: 'grandma', title: '跳绳十分钟', category: '运动', rule: '完成运动后拍一张照片或写一句记录', cents: 300, required: false, status: 'active', due: isoDay(0), repeat: 'daily' },
    { id: 't3', by: 'grandma', title: '读课文十五分钟', category: '作业', rule: '读完语文课文，写下你最喜欢的一句', cents: 250, required: false, status: 'open', due: isoDay(1) },
    { id: 't4', by: 'grandma', title: '给花浇水', category: '家务', rule: '给阳台的绿萝浇水，拍一张花盆的照片。', cents: 200, required: true, status: 'review', due: isoDay(-1) },
    { id: 't5', by: 'grandma', title: '倒垃圾', category: '家务', rule: '晚饭后把垃圾拿到楼下垃圾桶。', cents: 100, required: false, status: 'done', due: isoDay(-2), repeat: 'daily' },
    { id: 't6', by: 'grandma', title: '叠被子', category: '家务', rule: '起床后把被子叠整齐。', cents: 50, required: false, status: 'done', due: isoDay(-3) },
    { id: 't7', by: 'grandma', title: '洗自己的袜子', category: '家务', rule: '洗完晾到阳台，拍一张晾好的照片。', cents: 150, required: true, status: 'open', due: isoDay(-1) }
  ];
}

export function defaultWishes(): Wish[] {
  return [
    { id: 'w1', title: '冰淇淋一支', target: 500 },
    { id: 'w2', title: '新绘本一本', target: 2500 },
    { id: 'w3', title: '乐高小套装', target: 6000 }
  ];
}

export function defaultMembers(): Member[] {
  return [
    { key: 'grandma', name: '奶奶', desc: '发布 · 验收', initial: '奶' },
    { key: 'parent', name: '妈妈', desc: '发布 · 验收', initial: '妈' },
    { key: 'child', name: '小满', desc: '领取 · 提交凭证', initial: '满' }
  ];
}

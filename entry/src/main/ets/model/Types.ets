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
  return [];
}

export function defaultWishes(): Wish[] {
  return [];
}

export function defaultMembers(): Member[] {
  return [
    { key: 'grandma', name: '长辈', desc: '发布 · 验收', initial: '长' },
    { key: 'parent', name: '家长', desc: '发布 · 验收', initial: '家' },
    { key: 'child', name: '孩子', desc: '领取 · 提交凭证', initial: '孩' }
  ];
}

export const PRIVACY_TEXT: string = 'iLin（来领）隐私政策\n\n' +
  'iLin（来领）是一款家庭任务与零花钱管理应用。我们非常重视您和家人的个人信息保护。\n\n' +
  '1. 我们不在服务器收集或上传您的个人信息。本应用无需注册登录，无需联网即可使用。\n\n' +
  '2. 应用内创建的任务、成员、心愿、零花钱与收支记录、任务凭证照片等数据，全部保存在您的设备本地；您在应用内删除相关数据或卸载应用后，这些数据将随之删除。\n\n' +
  '3. 设备权限说明：相机 / 相册仅在您主动为任务凭证拍照或选图时使用；振动仅用于操作反馈。本应用不申请网络、定位、通讯录、短信、麦克风等权限。\n\n' +
  '4. 本应用不集成任何第三方 SDK，不接入广告或统计分析服务。\n\n' +
  '5. 本应用面向家庭场景设计，儿童在家长或长辈的指导下使用；本应用不收集儿童个人信息。\n\n' +
  '6. 完整隐私政策：https://github.com/xiaoxuan0820-ctrl/ilin/blob/main/PRIVACY.md\n' +
  '联系方式：https://github.com/xiaoxuan0820-ctrl/ilin/issues';

export interface ParsedParcelInfo {
  code: string;
  station: string;
  courier: string;
}

export interface ParcelInfo {
  id: string;
  courierName: string;
  pickupCode: string;
  stationName: string;
  arrivalTime: string;
  isPickedUp: boolean;
  pickupTime?:string;
}

export interface ParcelGroup {
  stationName: string;
  parcels: ParcelInfo[];
}

export enum WaitingReminderLevel {
  NONE = 0,
  THREE_DAYS = 1,
  SEVEN_DAYS = 2
}

export interface WaitingReminder {
  level: WaitingReminderLevel;
  message: string;
}

const THREE_DAYS_IN_MILLISECONDS: number = 3 * 24 * 60 * 60 * 1000;
const SEVEN_DAYS_IN_MILLISECONDS: number = 7 * 24 * 60 * 60 * 1000;

export function createInitialParcels(): ParcelInfo[] {
  return [
  ];
}

export function getPendingParcels(parcels: ParcelInfo[]): ParcelInfo[] {
  return parcels.filter((parcel: ParcelInfo) => !parcel.isPickedUp);
}

export function getPickedUpParcels(parcels: ParcelInfo[]): ParcelInfo[] {
  return parcels.filter((parcel: ParcelInfo) => parcel.isPickedUp);
}

export function groupParcelsByStation(parcels: ParcelInfo[]): ParcelGroup[] {
  const groups: ParcelGroup[] = [];
  parcels.forEach((parcel: ParcelInfo) => {
    const groupIndex: number = groups.findIndex((group: ParcelGroup) => {
      return group.stationName === parcel.stationName;
    });
    if (groupIndex >= 0) {
      groups[groupIndex].parcels.push(parcel);
    } else {
      groups.push({
        stationName: parcel.stationName,
        parcels: [parcel]
      });
    }
  });
  return groups;
}

// 修复：正则表达式补上了反斜杠 \d，去掉了末尾多余的 5
export function parseArrivalTime(arrivalTime: string): number | undefined {
  const formatPattern: RegExp = /^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})$/;
  const matchedParts: RegExpMatchArray | null = arrivalTime.match(formatPattern);
  if (matchedParts === null) {
    return undefined;
  }

  const year: number = Number(matchedParts[1]);
  const month: number = Number(matchedParts[2]);
  const day: number = Number(matchedParts[3]);
  const hour: number = Number(matchedParts[4]);
  const minute: number = Number(matchedParts[5]);

  if (month < 1 || month > 12 || day < 1 || day > 31 || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
    return undefined;
  }

  const parsedDate: Date = new Date(year, month - 1, day, hour, minute, 0, 0);

  if (parsedDate.getFullYear() !== year || parsedDate.getMonth() !== month - 1 ||
    parsedDate.getDate() !== day || parsedDate.getHours() !== hour ||
    parsedDate.getMinutes() !== minute) {
    return undefined;
  }

  return parsedDate.getTime();
}

export function getWaitingReminder(parcel: ParcelInfo, currentTime: number): WaitingReminder {
  if (parcel.isPickedUp) {
    return {
      level: WaitingReminderLevel.NONE,
      message: ''
    };
  }

  const arrivalTimestamp: number | undefined = parseArrivalTime(parcel.arrivalTime);
  if (arrivalTimestamp === undefined) {
    return {
      level: WaitingReminderLevel.NONE,
      message: ''
    };
  }

  const waitingTime: number = currentTime - arrivalTimestamp;

  if (waitingTime >= SEVEN_DAYS_IN_MILLISECONDS) {
    return {
      level: WaitingReminderLevel.SEVEN_DAYS,
      message: '已等待 7 天及以上，请尽快取件'
    };
  }

  if (waitingTime >= THREE_DAYS_IN_MILLISECONDS) {
    return {
      level: WaitingReminderLevel.THREE_DAYS,
      message: '已等待 3 天'
    };
  }

  return {
    level: WaitingReminderLevel.NONE,
    message: ''
  };
}

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}
export function formatDateTime(date: Date): string {
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())} ` +
    `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

export function parseParcelMessage(text: string): ParsedParcelInfo {
  let code: string = '';
  let station: string = '';
  let courier: string = '';

  const codeMatch: RegExpMatchArray | null = text.match(/(?:凭|取件码为|取件码|提取码|提货码|码)[\s:：为]*([A-Za-z0-9\-]+)/i);
  if (codeMatch && codeMatch[1]) {
    code = codeMatch[1];
  } else {
    const fallbackMatch: RegExpMatchArray | null = text.match(/\b(\d{1,3}-\d{1,3}-\d{3,5}|\d{5,8})\b/);
    if (fallbackMatch && fallbackMatch[1]) {
      code = fallbackMatch[1];
    }
  }

  const clauses: string[] = text.split(/[,，。！!？?\s]/);
  for (let i = 0; i < clauses.length; i++) {
    const clause = clauses[i];
    if (clause.includes('驿站') || clause.includes('代理点') || clause.includes('车棚') ||
      clause.includes('快递') || clause.includes('超市') || clause.includes('门卫') ||
      clause.includes('收发室') || clause.includes('服务中心')) {

      const match: RegExpMatchArray | null = clause.match(/(?:到达|送至|存放于|在|到|凭)(.*?(?:驿站|代理点|车棚|快递|超市|门卫|收发室|服务中心))/);
      if (match && match[1]) {
        station = match[1].trim();
      } else {
        station = clause.trim();
      }

      if (station.length > 15) {
        const fallbackStation: RegExpMatchArray | null = clause.match(/([\u4e00-\u9fa5A-Za-z0-9]{2,10}(?:驿站|代理点|车棚|快递|超市))/);
        if (fallbackStation && fallbackStation[1]) {
          station = fallbackStation[1];
        }
      }
      break;
    }
  }

  const bracketMatch: RegExpMatchArray | null = text.match(/【(.*?)】/);
  if (bracketMatch && bracketMatch[1]) {
    courier = bracketMatch[1];
  } else {
    const couriers: string[] = ['中通', '圆通', '申通', '韵达', '顺丰', '极兔', '京东', '邮政', '菜鸟', '百世', '兔喜'];
    for (let i = 0; i < couriers.length; i++) {
      if (text.includes(couriers[i])) {
        courier = couriers[i] + '快递';
        break;
      }
    }
  }

  const result: ParsedParcelInfo = {
    code: code,
    station: station,
    courier: courier
  };

  return result;
}
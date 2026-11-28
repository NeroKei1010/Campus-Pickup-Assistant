export interface ParcelInfo {
  id: string;
  courierName: string;
  pickupCode: string;
  stationName: string;
  arrivalTime: string;
  isPickedUp: boolean;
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
    {
      id: 'parcel-1',
      courierName: '中通快递',
      pickupCode: 'A10286',
      stationName: '东区菜鸟驿站',
      arrivalTime: '今天 10:30',
      isPickedUp: false
    },
    {
      id: 'parcel-2',
      courierName: '圆通速递',
      pickupCode: 'B58321',
      stationName: '东区菜鸟驿站',
      arrivalTime: '昨天 16:20',
      isPickedUp: false
    },
    {
      id: 'parcel-3',
      courierName: '韵达快递',
      pickupCode: 'C72915',
      stationName: '西区快递中心',
      arrivalTime: '昨天 11:05',
      isPickedUp: false
    }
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

  if (month < 1 || month > 12 || day < 1 || day > 31 ||
    hour < 0 || hour > 23 || minute < 0 || minute > 59) {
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
      message: '已等待 7 天，请尽快取件'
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

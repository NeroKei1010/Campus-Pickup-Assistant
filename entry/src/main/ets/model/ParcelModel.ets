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

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

export function formatDateTime(date: Date): string {
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())} ` +
    `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

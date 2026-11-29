import { preferences } from '@kit.ArkData';
import { Context } from '@kit.AbilityKit';
import { ParcelInfo } from '../model/ParcelModel';

const PREFERENCES_NAME: string = 'campus_parcel_preferences';
const PARCELS_KEY: string = 'parcels';

export interface ParcelLoadResult {
  hasSavedData: boolean;
  parcels: ParcelInfo[];
}

function isValidParcel(parcel: ParcelInfo): boolean {
  return typeof parcel.id === 'string' &&
    typeof parcel.courierName === 'string' &&
    typeof parcel.pickupCode === 'string' &&
    typeof parcel.stationName === 'string' &&
    typeof parcel.arrivalTime === 'string' &&
    typeof parcel.isPickedUp === 'boolean';
}

function parseParcels(value: string): ParcelInfo[] {
  const parsed: ParcelInfo[] = JSON.parse(value) as ParcelInfo[];
  if (!Array.isArray(parsed) || !parsed.every((parcel: ParcelInfo) => isValidParcel(parcel))) {
    throw new Error('本地包裹数据格式无效');
  }
  return parsed;
}

export async function loadParcels(context: Context): Promise<ParcelLoadResult> {
  try {
    const parcelPreferences: preferences.Preferences =
      await preferences.getPreferences(context, PREFERENCES_NAME);
    const hasSavedData: boolean = await parcelPreferences.has(PARCELS_KEY);

    if (!hasSavedData) {
      return {
        hasSavedData: false,
        parcels: []
      };
    }

    const storedValue: preferences.ValueType = await parcelPreferences.get(PARCELS_KEY, '');
    if (typeof storedValue !== 'string' || storedValue.length === 0) {
      throw new Error('本地包裹数据为空或类型无效');
    }

    return {
      hasSavedData: true,
      parcels: parseParcels(storedValue)
    };
  } catch (error) {
    throw new Error('读取本地包裹数据失败');
  }
}

export async function saveParcels(context: Context, parcels: ParcelInfo[]): Promise<void> {
  try {
    const parcelPreferences: preferences.Preferences =
      await preferences.getPreferences(context, PREFERENCES_NAME);
    await parcelPreferences.put(PARCELS_KEY, JSON.stringify(parcels));
    await parcelPreferences.flush();
  } catch (error) {
    throw new Error('保存本地包裹数据失败');
  }
}

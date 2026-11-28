import {
  ParcelGroup,
  ParcelInfo,
  WaitingReminder,
  WaitingReminderLevel,
  createInitialParcels,
  formatDateTime,
  getPendingParcels,
  getPickedUpParcels,
  getWaitingReminder,
  groupParcelsByStation
} from '../model/ParcelModel';
import { Context } from '@kit.AbilityKit';
import { ParcelLoadResult, loadParcels, saveParcels } from '../storage/ParcelStorage';

@Entry
@Component
struct Index {
  @State private parcels: ParcelInfo[] = createInitialParcels();
  @State private showAddForm: boolean = false;
  @State private courierNameInput: string = '';
  @State private pickupCodeInput: string = '';
  @State private stationNameInput: string = '';
  @State private arrivalTimeInput: string = formatDateTime(new Date());
  @State private validationMessage: string = '';
  @State private currentTab: number = 0;
  @State private storageMessage: string = '';
  @State private isStorageReady: boolean = false;
  @State private reminderCalculationTime: number = Date.now();
  @State private pendingCount: number = 0;
  @State private parcelGroups: ParcelGroup[] = [];
  @State private pickedUpParcels: ParcelInfo[] = [];
  private storageContext: Context | undefined = undefined;
  private nextParcelId: number = 4;

  aboutToAppear(): void {
    this.storageContext = this.getUIContext().getHostContext() as Context;
    this.applyParcels(this.parcels);
    this.initializeParcels();
  }

  onPageShow(): void {
    this.reminderCalculationTime = Date.now();
  }

  private async initializeParcels(): Promise<void> {
    if (this.storageContext === undefined) {
      this.storageMessage = '无法初始化本地存储，当前使用默认数据';
      this.isStorageReady = true;
      return;
    }

    try {
      const result: ParcelLoadResult = await loadParcels(this.storageContext);
      if (result.hasSavedData) {
        this.applyParcels(result.parcels);
        this.updateNextParcelId();
      } else {
        try {
          await saveParcels(this.storageContext, this.parcels);
        } catch (error) {
          this.storageMessage = '初始化数据保存失败，当前仍可继续使用';
        }
      }
    } catch (error) {
      this.storageMessage = '读取本地数据失败，已保留当前数据';
    } finally {
      this.isStorageReady = true;
    }
  }

  private updateNextParcelId(): void {
    let maximumId: number = 3;
    this.parcels.forEach((parcel: ParcelInfo) => {
      const idValue: number = Number(parcel.id.replace('parcel-', ''));
      if (!Number.isNaN(idValue) && idValue > maximumId) {
        maximumId = idValue;
      }
    });
    this.nextParcelId = maximumId + 1;
  }

  private async persistParcels(parcels: ParcelInfo[]): Promise<void> {
    if (this.storageContext === undefined) {
      this.storageMessage = '本地存储不可用，本次修改可能无法保留';
      return;
    }

    try {
      await saveParcels(this.storageContext, parcels);
      this.storageMessage = '';
    } catch (error) {
      this.storageMessage = '保存失败，请稍后重试';
    }
  }

  private applyParcels(parcels: ParcelInfo[]): void {
    const updatedParcels: ParcelInfo[] = parcels.slice();
    const pendingParcels: ParcelInfo[] = getPendingParcels(updatedParcels);
    this.parcels = updatedParcels;
    this.pendingCount = pendingParcels.length;
    this.parcelGroups = groupParcelsByStation(pendingParcels);
    this.pickedUpParcels = getPickedUpParcels(updatedParcels);
  }

  private getParcelReminder(parcel: ParcelInfo): WaitingReminder {
    return getWaitingReminder(parcel, this.reminderCalculationTime);
  }

  private markAsPickedUp(parcelId: string): void {
    const updatedParcels: ParcelInfo[] = this.parcels.map((parcel: ParcelInfo) => {
      if (parcel.id !== parcelId) {
        return parcel;
      }

      return {
        id: parcel.id,
        courierName: parcel.courierName,
        pickupCode: parcel.pickupCode,
        stationName: parcel.stationName,
        arrivalTime: parcel.arrivalTime,
        isPickedUp: true
      };
    });
    this.applyParcels(updatedParcels);
    this.persistParcels(updatedParcels);
  }

  private openAddForm(): void {
    this.courierNameInput = '';
    this.pickupCodeInput = '';
    this.stationNameInput = '';
    this.arrivalTimeInput = formatDateTime(new Date());
    this.validationMessage = '';
    this.showAddForm = true;
  }

  private closeAddForm(): void {
    this.showAddForm = false;
    this.validationMessage = '';
  }

  private addParcel(): void {
    const pickupCode: string = this.pickupCodeInput.trim();
    const stationName: string = this.stationNameInput.trim();

    if (pickupCode.length === 0 || stationName.length === 0) {
      this.validationMessage = '请填写取件码和快递站点';
      return;
    }

    const courierName: string = this.courierNameInput.trim();
    const arrivalTime: string = this.arrivalTimeInput.trim();
    const newParcel: ParcelInfo = {
      id: `parcel-${this.nextParcelId}`,
      courierName: courierName.length > 0 ? courierName : '其他快递',
      pickupCode: pickupCode,
      stationName: stationName,
      arrivalTime: arrivalTime.length > 0 ? arrivalTime : formatDateTime(new Date()),
      isPickedUp: false
    };

    this.nextParcelId += 1;
    const updatedParcels: ParcelInfo[] = this.parcels.concat(newParcel);
    this.applyParcels(updatedParcels);
    this.persistParcels(updatedParcels);
    this.closeAddForm();
  }

  @Builder
  ParcelCard(parcel: ParcelInfo) {
    Column({ space: 14 }) {
      Row() {
        Text(parcel.courierName)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#17233D')

        Blank()

        Text(parcel.arrivalTime)
          .fontSize(13)
          .fontColor('#7A8499')
      }
      .width('100%')

      Row({ space: 10 }) {
        Text('取件码')
          .fontSize(13)
          .fontColor('#64708A')

        Text(parcel.pickupCode)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2878FF')
          .letterSpacing(1)

        Blank()

        Button('已取件')
          .height(34)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#2878FF')
          .backgroundColor('#EAF2FF')
          .borderRadius(17)
          .padding({ left: 14, right: 14 })
          .enabled(this.isStorageReady)
          .onClick(() => {
            this.markAsPickedUp(parcel.id);
          })
      }
      .width('100%')

      if (this.getParcelReminder(parcel).level !== WaitingReminderLevel.NONE) {
        Row() {
          Text(this.getParcelReminder(parcel).message)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.getParcelReminder(parcel).level === WaitingReminderLevel.SEVEN_DAYS ?
              '#C53B32' : '#A76800')
        }
        .padding({ left: 11, right: 11, top: 7, bottom: 7 })
        .backgroundColor(this.getParcelReminder(parcel).level === WaitingReminderLevel.SEVEN_DAYS ?
          '#FFF0EE' : '#FFF7E6')
        .borderRadius(8)
        .alignSelf(ItemAlign.Start)
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(14)
    .shadow({ radius: 10, color: '#0D1D3D0F', offsetX: 0, offsetY: 4 })
  }

  @Builder
  StationSection(group: ParcelGroup) {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text('●')
          .fontSize(10)
          .fontColor('#2878FF')

        Text(group.stationName)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#17233D')

        Text(`${group.parcels.length} 件`)
          .fontSize(13)
          .fontColor('#7A8499')
      }
      .width('100%')

      ForEach(group.parcels, (parcel: ParcelInfo) => {
        this.ParcelCard(parcel)
      }, (parcel: ParcelInfo) => parcel.id)
    }
    .width('100%')
  }

  @Builder
  NavigationItem(icon: string, label: string, selected: boolean, onSelect: () => void) {
    Column({ space: 4 }) {
      Text(icon)
        .fontSize(20)
        .fontColor(selected ? '#2878FF' : '#8D96A8')

      Text(label)
        .fontSize(12)
        .fontWeight(selected ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(selected ? '#2878FF' : '#8D96A8')
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .onClick(onSelect)
  }

  @Builder
  BottomNavigation() {
    Column() {
      Divider()
        .color('#E8EDF5')

      Row() {
        this.NavigationItem('⌂', '首页', this.currentTab === 0, () => {
          this.currentTab = 0;
          this.reminderCalculationTime = Date.now();
        })
        this.NavigationItem('✓', '已取件', this.currentTab === 1, () => {
          this.currentTab = 1;
        })
        this.NavigationItem('●', '我的', false, () => {
        })
      }
      .width('100%')
      .height(64)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.White)
    }
    .width('100%')
  }

  @Builder
  StorageNotice() {
    if (this.storageMessage.length > 0) {
      Text(this.storageMessage)
        .width('100%')
        .fontSize(13)
        .fontColor('#A33A4A')
        .backgroundColor('#FFF0F2')
        .padding({ left: 20, right: 20, top: 9, bottom: 9 })
    }
  }

  @Builder
  FormField(label: string, placeholder: string, value: string,
    onValueChange: (value: string) => void) {
    Column({ space: 7 }) {
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#34405A')

      TextInput({ text: value, placeholder: placeholder })
        .width('100%')
        .height(46)
        .fontSize(15)
        .fontColor('#17233D')
        .placeholderColor('#A3ABBA')
        .backgroundColor('#F5F8FC')
        .borderRadius(10)
        .padding({ left: 13, right: 13 })
        .onChange(onValueChange)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  AddParcelForm() {
    Column({ space: 17 }) {
      Row() {
        Column({ space: 4 }) {
          Text('添加包裹')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#17233D')

          Text('填写包裹信息，带 * 的项目为必填')
            .fontSize(13)
            .fontColor('#7A8499')
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Button('×')
          .width(36)
          .height(36)
          .fontSize(22)
          .fontColor('#64708A')
          .backgroundColor('#F1F4F9')
          .borderRadius(18)
          .onClick(() => {
            this.closeAddForm();
          })
      }
      .width('100%')

      this.FormField('快递公司', '例如：中通快递', this.courierNameInput, (value: string) => {
        this.courierNameInput = value;
      })

      this.FormField('取件码 *', '请输入取件码', this.pickupCodeInput, (value: string) => {
        this.pickupCodeInput = value;
        this.validationMessage = '';
      })

      this.FormField('快递站点 *', '例如：东区菜鸟驿站', this.stationNameInput, (value: string) => {
        this.stationNameInput = value;
        this.validationMessage = '';
      })

      this.FormField('到达时间', '格式：2026-11-28 20:30', this.arrivalTimeInput, (value: string) => {
        this.arrivalTimeInput = value;
      })

      if (this.validationMessage.length > 0) {
        Text(this.validationMessage)
          .width('100%')
          .fontSize(13)
          .fontColor('#D9485F')
      }

      Row({ space: 12 }) {
        Button('取消')
          .layoutWeight(1)
          .height(46)
          .fontSize(15)
          .fontColor('#4E5B73')
          .backgroundColor('#EEF2F7')
          .borderRadius(12)
          .onClick(() => {
            this.closeAddForm();
          })

        Button('确认添加')
          .layoutWeight(1)
          .height(46)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor('#2878FF')
          .borderRadius(12)
          .onClick(() => {
            this.addParcel();
          })
      }
      .width('100%')
      .margin({ top: 3 })
    }
    .width('90%')
    .constraintSize({ maxWidth: 420 })
    .padding(22)
    .backgroundColor(Color.White)
    .borderRadius(20)
    .shadow({ radius: 24, color: '#25314D33', offsetX: 0, offsetY: 8 })
  }

  @Builder
  PickedUpRecordCard(parcel: ParcelInfo) {
    Column({ space: 13 }) {
      Row() {
        Text(parcel.courierName)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#17233D')

        Blank()

        Text('已取件')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#28A06A')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#E8F7F0')
          .borderRadius(13)
      }
      .width('100%')

      Row({ space: 8 }) {
        Text('取件码')
          .fontSize(13)
          .fontColor('#7A8499')

        Text(parcel.pickupCode)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#34405A')
      }
      .width('100%')

      Divider()
        .color('#EEF1F6')

      Row() {
        Text(parcel.stationName)
          .fontSize(13)
          .fontColor('#56627A')

        Blank()

        Text(parcel.arrivalTime)
          .fontSize(13)
          .fontColor('#8A93A5')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(14)
    .shadow({ radius: 10, color: '#0D1D3D0F', offsetX: 0, offsetY: 4 })
  }

  @Builder
  PickedUpContent() {
    Column() {
      Column({ space: 4 }) {
        Text('已取件记录')
          .fontSize(25)
          .fontWeight(FontWeight.Bold)
          .fontColor('#17233D')

        Text(`共 ${this.pickedUpParcels.length} 条记录`)
          .fontSize(13)
          .fontColor('#7A8499')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 18, bottom: 16 })

      this.StorageNotice()

      if (this.pickedUpParcels.length === 0) {
        Column({ space: 12 }) {
          Text('✓')
            .fontSize(42)
            .fontColor('#B7C7E5')

          Text('还没有已取件记录')
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor('#56627A')

          Text('在首页将包裹标记为已取件后，会显示在这里')
            .fontSize(13)
            .fontColor('#929BAD')
            .textAlign(TextAlign.Center)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: 36, right: 36, bottom: 50 })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            ForEach(this.pickedUpParcels, (parcel: ParcelInfo) => {
              this.PickedUpRecordCard(parcel)
            }, (parcel: ParcelInfo) => parcel.id)
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 6, bottom: 18 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }

      this.BottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F8FC')
  }

  @Builder
  HomeContent() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('校园取件助手')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
            .fontColor('#17233D')

          Text('轻松管理你的校园包裹')
            .fontSize(13)
            .fontColor('#7A8499')
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Button('+ 添加包裹')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor('#2878FF')
          .borderRadius(20)
          .height(40)
          .padding({ left: 16, right: 16 })
          .enabled(this.isStorageReady)
          .onClick(() => {
            this.openAddForm();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18, bottom: 14 })
      .backgroundColor('#F5F8FC')

      this.StorageNotice()

      Scroll() {
        Column({ space: 22 }) {
          Column({ space: 6 }) {
            Text('待取包裹')
              .fontSize(14)
              .fontColor('#DDE8FF')

            Row({ space: 8 }) {
              Text(`${this.pendingCount}`)
                .fontSize(42)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)

              Text('件')
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .margin({ top: 14 })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(20)
          .backgroundColor('#2878FF')
          .borderRadius(18)

          ForEach(this.parcelGroups, (group: ParcelGroup) => {
            this.StationSection(group)
          }, (group: ParcelGroup) => group.stationName)

          Blank()
            .height(4)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 8, bottom: 18 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      this.BottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F8FC')
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.currentTab === 0) {
        this.HomeContent()
      } else {
        this.PickedUpContent()
      }

      if (this.showAddForm) {
        Column() {
          this.AddParcelForm()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#660B1830')
        .padding({ top: 20, bottom: 20 })
      }
    }
    .width('100%')
    .height('100%')
  }
}

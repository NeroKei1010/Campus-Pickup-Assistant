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
  groupParcelsByStation,
  parseParcelMessage,
  ParsedParcelInfo
} from '../model/ParcelModel';
import { Context } from '@kit.AbilityKit';
import { ParcelLoadResult, loadParcels, saveParcels } from '../storage/ParcelStorage';

export interface SavedStation {
  id: string;
  name: string;
}

@Entry
@Component
struct Index {
  @State private showStationForm: boolean = false;
  @State private showAddStationForm: boolean = false;
  @State private newStationName: string = '';
  @State private newStationAddress: string = '';
  @State private savedStations: SavedStation[] = [
    { id: 's1', name: '东区菜鸟驿站' },
    { id: 's2', name: '西区快递中心' }
  ];

  @State private showArrivalBanner: boolean = false;
  @State private mockStationName: string = '东区菜鸟驿站';
  @State private mockParcelCount: number = 2;

  @State private parcels: ParcelInfo[] = createInitialParcels();
  @State private showAddForm: boolean = false;
  @State private courierNameInput: string = '';
  @State private pickupCodeInput: string = '';
  @State private stationNameInput: string = '';
  @State private arrivalTimeInput: string = formatDateTime(new Date());
  @State private smartInput: string = '';
  @State private validationMessage: string = '';
  @State private currentTab: number = 0;
  @State private storageMessage: string = '';
  @State private isStorageReady: boolean = false;
  @State private reminderCalculationTime: number = Date.now();
  @State private pendingCount: number = 0;
  @State private parcelGroups: ParcelGroup[] = [];
  @State private pickedUpParcels: ParcelInfo[] = [];
  @State private isSmartMode: boolean = false;
  @State private editingParcelId: string = '';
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
      this.storageMessage = "无法初始化本地存储，当前使用默认数据";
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
        isPickedUp: true,
        pickupTime: formatDateTime(new Date())
      };
    });
    this.applyParcels(updatedParcels);
    this.persistParcels(updatedParcels);
  }

  private undoPickedUp(parcelId: string): void {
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
        isPickedUp: false,
        pickupTime: undefined
      };
    });
    this.applyParcels(updatedParcels);
    this.persistParcels(updatedParcels);
  }

  private deleteParcel(parcelId: string): void {
    this.getUIContext().showAlertDialog({
      title: "删除提示",
      message: '确定要删除这条包裹记录吗？',
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '确定',
        fontColor: '#D9485F',
        action: () => {
          const updatedParcels: ParcelInfo[] = this.parcels.filter((parcel: ParcelInfo) => {
            return parcel.id !== parcelId;
          });
          this.applyParcels(updatedParcels);
          this.persistParcels(updatedParcels);
        }
      }
    });
  }

  private openAddForm(): void {
    this.editingParcelId = '';
    this.isSmartMode = false;
    this.smartInput = '';
    this.courierNameInput = '';
    this.pickupCodeInput = '';
    this.stationNameInput = '';
    this.arrivalTimeInput = formatDateTime(new Date());
    this.validationMessage = '';
    this.showAddForm = true;
  }

  private openEditForm(parcel: ParcelInfo): void {
    this.editingParcelId = parcel.id;
    this.isSmartMode = false;
    this.smartInput = '';
    this.courierNameInput = parcel.courierName;
    this.pickupCodeInput = parcel.pickupCode;
    this.stationNameInput = parcel.stationName;
    this.arrivalTimeInput = parcel.arrivalTime;
    this.validationMessage = '';
    this.showAddForm = true;
  }

  private closeAddForm(): void {
    this.showAddForm = false;
    this.validationMessage = '';
  }

  private addParcel(): void {
    let pickupCode: string = this.pickupCodeInput.trim();
    let stationName: string = this.stationNameInput.trim();
    let courierName: string = this.courierNameInput.trim();

    if (this.isSmartMode && this.smartInput.length > 0) {
      const parsed: ParsedParcelInfo = parseParcelMessage(this.smartInput);
      if (parsed.code) pickupCode = parsed.code;
      if (parsed.station) stationName = parsed.station;
      if (parsed.courier) courierName = parsed.courier;
    }

    if (pickupCode.length === 0 || stationName.length === 0) {
      this.validationMessage = "请填写取件码和快递站点（或检查短信格式）";
      return;
    }

    const arrivalTime: string = this.arrivalTimeInput.trim();
    let updatedParcels: ParcelInfo[] = [];

    if (this.editingParcelId) {
      updatedParcels = this.parcels.map((parcel: ParcelInfo) => {
        if (parcel.id === this.editingParcelId) {
          return {
            id: parcel.id,
            courierName: courierName.length > 0 ? courierName : '其他快递',
            pickupCode: pickupCode,
            stationName: stationName,
            arrivalTime: arrivalTime.length > 0 ? arrivalTime : formatDateTime(new Date()),
            isPickedUp: parcel.isPickedUp,
            pickupTime: parcel.pickupTime
          };
        }
        return parcel;
      });
    } else {
      const newParcel: ParcelInfo = {
        id: `parcel-${this.nextParcelId}`,
        courierName: courierName.length > 0 ? courierName : '其他快递',
        pickupCode: pickupCode,
        stationName: stationName,
        arrivalTime: arrivalTime.length > 0 ? arrivalTime : formatDateTime(new Date()),
        isPickedUp: false
      };
      this.nextParcelId += 1;
      updatedParcels = this.parcels.concat(newParcel);
    }

    this.applyParcels(updatedParcels);
    this.persistParcels(updatedParcels);
    this.closeAddForm();
  }

  @Builder
  ArrivalBanner() {
    Row({ space: 12 }) {
      Stack() {
        Circle({ width: 36, height: 36 }).fill('#EAF2FF')
        Text('📍').fontSize(20)
      }
      Column({ space: 3 }) {
        Text(`您已到达 ${this.mockStationName} 附近`)
          .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Text(`有 ${this.mockParcelCount} 个包裹待取，记得去拿哦！`)
          .fontSize(12).fontColor('#7A8499')
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Text('✕').fontSize(16).fontColor('#8D96A8').padding(8)
        .onClick(() => { this.showArrivalBanner = false; })
    }
    .width('90%').padding(16).backgroundColor(Color.White).borderRadius(16)
    .shadow({ radius: 20, color: '#1A2878FF', offsetX: 0, offsetY: 8 })
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: -50 })))
    .margin({ top: 16 })
  }

  @Builder
  StationManageForm() {
    Column({ space: 16 }) {
      Row() {
        Text("已保存的驿站").fontSize(20).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Blank()
        Button('x').width(32).height(32).fontSize(18).fontColor('#64708A').backgroundColor('#F1F4F9').borderRadius(16)
          .onClick(() => { this.showStationForm = false; })
      }.width('100%')

      Text('前往“我的”页面可以添加新的驿站地址')
        .fontSize(12).fontColor('#8D96A8').width('100%')

      List() {
        ForEach(this.savedStations, (station: SavedStation) => {
          ListItem() {
            Row() {
              Text(station.name).fontSize(15).fontColor('#17233D')
              Blank()
              Text('删除').fontSize(13).fontColor('#D9485F')
                .onClick(() => {
                  this.savedStations = this.savedStations.filter((s: SavedStation) => s.id !== station.id);
                })
            }.width('100%').padding({ top: 12, bottom: 12 })
          }
        }, (station: SavedStation) => station.id)
      }.width('100%').height(200).divider({ strokeWidth: 1, color: '#EEF1F6' })

      Button('关闭')
        .width('100%').height(44).fontSize(16).backgroundColor('#F1F4F9').fontColor('#34405A').borderRadius(12)
        .onClick(() => { this.showStationForm = false; })
    }
    .width('90%').padding(22).backgroundColor(Color.White).borderRadius(20)
    .shadow({ radius: 24, color: '#25314D33', offsetX: 0, offsetY: 8 })
    .hitTestBehavior(HitTestMode.Block)
  }

  @Builder
  AddStationAddressForm() {
    Column({ space: 17 }) {
      Row() {
        Text("添加取件驿站").fontSize(20).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Blank()
        Button('x').width(32).height(32).fontSize(18).fontColor('#64708A').backgroundColor('#F1F4F9').borderRadius(16)
          .onClick(() => { this.showAddStationForm = false; })
      }.width('100%')

      Column({ space: 7 }) {
        Row() {
          Text('* ').fontSize(14).fontColor('#D9485F').fontWeight(FontWeight.Bold)
          Text('驿站名称').fontSize(14).fontWeight(FontWeight.Medium).fontColor('#34405A')
        }.width('100%')
        TextInput({ text: this.newStationName, placeholder: '例如：东区菜鸟驿站' })
          .width('100%').height(46).fontSize(15).backgroundColor('#F5F8FC').borderRadius(10)
          .onChange((value: string) => { this.newStationName = value; })
      }.width('100%').alignItems(HorizontalAlign.Start)

      Column({ space: 7 }) {
        Row() {
          Text('* ').fontSize(14).fontColor('#D9485F').fontWeight(FontWeight.Bold)
          Text('驿站地址').fontSize(14).fontWeight(FontWeight.Medium).fontColor('#34405A')
        }.width('100%')
        TextInput({ text: this.newStationAddress, placeholder: '例如：交大西十五车棚代理点' })
          .width('100%').height(46).fontSize(15).backgroundColor('#F5F8FC').borderRadius(10)
          .onChange((value: string) => { this.newStationAddress = value; })
      }.width('100%').alignItems(HorizontalAlign.Start)

      Row({ space: 12 }) {
        Button('取消').layoutWeight(1).height(46).fontSize(15).fontColor('#4E5B73').backgroundColor('#EEF2F7').borderRadius(12)
          .onClick(() => { this.showAddStationForm = false; })
        Button('保存')
          .layoutWeight(1).height(46).fontSize(15).fontColor(Color.White).backgroundColor('#2878FF').borderRadius(12)
          .onClick(() => {
            if (this.newStationName.trim() && this.newStationAddress.trim()) {
              this.savedStations.push({
                id: `station-${Date.now()}`,
                name: `${this.newStationName} (${this.newStationAddress})`
              });
              this.newStationName = '';
              this.newStationAddress = '';
              this.showAddStationForm = false;
            }
          })
      }.width('100%').margin({ top: 10 })
    }
    .width('90%').padding(22).backgroundColor(Color.White).borderRadius(20)
    .shadow({ radius: 24, color: '#25314D33', offsetX: 0, offsetY: 8 })
    .hitTestBehavior(HitTestMode.Block)
  }

  @Builder
  ParcelCard(parcel: ParcelInfo) {
    Column({ space: 14 }) {
      Row() {
        Text(parcel.courierName).fontSize(16).fontWeight(FontWeight.Medium).fontColor('#17233D')
        Blank()
        Text(`${parcel.arrivalTime} 送达`).fontSize(13).fontColor('#7A8499').margin({ right: 12 })
        Text('编辑').fontSize(13).fontColor('#2878FF')
          .onClick(() => { this.openEditForm(parcel); }).margin({ right: 16 })
        Image($r('app.media.ic_delete')).width(16).height(16).fillColor('#D9485F').margin({ bottom: 1 })
          .onClick(() => { this.deleteParcel(parcel.id); })
      }.width('100%').alignItems(VerticalAlign.Bottom)

      Row({ space: 10 }) {
        Text("取件码").fontSize(13).fontColor('#64708A')
        Text(parcel.pickupCode).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#2878FF').letterSpacing(1)
        Blank()
        Button('已取件').height(34).fontSize(13).fontWeight(FontWeight.Medium)
          .fontColor(Color.White).backgroundColor('#2878FF').borderRadius(17).padding({ left: 14, right: 14 })
          .enabled(this.isStorageReady).onClick(() => { this.markAsPickedUp(parcel.id); })
      }.width('100%')

      if (this.getParcelReminder(parcel).level !== WaitingReminderLevel.NONE) {
        Row() {
          Text(this.getParcelReminder(parcel).message).fontSize(12).fontWeight(FontWeight.Medium)
            .fontColor(this.getParcelReminder(parcel).level === WaitingReminderLevel.SEVEN_DAYS ? '#C53B32' : '#A76800')
        }
        .padding({ left: 11, right: 11, top: 7, bottom: 7 })
        .backgroundColor(this.getParcelReminder(parcel).level === WaitingReminderLevel.SEVEN_DAYS ? '#FFF0EE' : '#FFF7E6')
        .borderRadius(8).alignSelf(ItemAlign.Start)
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(14)
    .shadow({ radius: 10, color: '#0D1D3D0F', offsetX: 0, offsetY: 4 })
    .stateStyles({
      normal: {
        .scale({ x: 1, y: 1 })
      },
      pressed: {
        .scale({ x: 0.97, y: 0.97 })
      }
    })
    .animation({ duration: 250, curve: Curve.FastOutSlowIn })
  }

  @Builder
  StationSection(group: ParcelGroup) {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Row() {
          Text(group.stationName.substring(0, 1)).fontSize(12).fontColor(Color.White).fontWeight(FontWeight.Bold)
        }.width(24).height(24).backgroundColor('#2878FF').borderRadius(6).justifyContent(FlexAlign.Center)
        Text(group.stationName).fontSize(17).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Text(`${group.parcels.length}件`).fontSize(13).fontColor('#7A8499')
      }.width('100%')

      ForEach(group.parcels, (parcel: ParcelInfo) => {
        this.ParcelCard(parcel)
      }, (parcel: ParcelInfo) => parcel.id)
    }.width('100%')
  }

  @Builder
  NavigationItem(iconRes: Resource, label: string, selected: boolean, onSelect: () => void) {
    Column({ space: 4 }) {
      Image(iconRes)
        .width(40)
        .height(40)
        .fillColor(selected ? '#2878FF' : '#8D96A8')
        .scale({ x: selected ? 1.2 : 1, y: selected ? 1.2 : 1 })
        .translate({ y: selected ? -2 : 0 })
        .animation({ duration: 300, curve: Curve.Friction })

      Text(label)
        .fontSize(10)
        .fontWeight(selected ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(selected ? '#2878FF' : '#8D96A8')
        .scale({ x: selected ? 1.1 : 1, y: selected ? 1.1 : 1 })
        .animation({ duration: 300, curve: Curve.Friction })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .stateStyles({
      normal: {
        .scale({ x: 1, y: 1 })
        .opacity(1)
      },
      pressed: {
        .scale({ x: 0.85, y: 0.85 })
        .opacity(0.7)
      }
    })
    .animation({ duration: 150, curve: Curve.EaseOut })
    .onClick(onSelect)
  }

  @Builder
  BottomNavigation() {
    Column() {
      Divider().color('#E8EDF5')
      Row() {
        this.NavigationItem($r('app.media.ic_home'), '首页', this.currentTab === 0, () => {
          this.currentTab = 0;
          this.reminderCalculationTime = Date.now();
        })
        this.NavigationItem($r('app.media.ic_record'), '已取件', this.currentTab === 1, () => {
          this.currentTab = 1;
        })
        this.NavigationItem($r('app.media.ic_user'), '我的', this.currentTab === 2, () => {
          this.currentTab = 2;
        })
      }
      .width('100%')
      .height(70)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.White)
      .stateStyles({
        normal: {
          .scale({ x: 1, y: 1 })
        },
        pressed: {
          .scale({ x: 0.98, y: 0.98 })
        }
      })
      .animation({ duration: 200, curve: Curve.EaseOut })
    }
    .width('100%')
  }

  @Builder
  StorageNotice() {
    if (this.storageMessage.length > 0) {
      Text(this.storageMessage).width('100%').fontSize(13).fontColor('#A33A4A').backgroundColor('#FFF0F2')
        .padding({ left: 20, right: 20, top: 9, bottom: 9 })
    }
  }

  @Builder
  FormField(label: string, placeholder: string, value: string, isRequired: boolean, onValueChange: (value: string) => void) {
    Column({ space: 7 }) {
      Row() {
        if (isRequired) { Text('* ').fontSize(14).fontColor('#D9485F').fontWeight(FontWeight.Bold) }
        Text(label).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#34405A')
      }.width('100%')
      TextInput({ text: value, placeholder: placeholder }).width('100%').height(46).fontSize(15)
        .fontColor('#17233D').placeholderColor('#A3ABBA').backgroundColor('#F5F8FC').borderRadius(10)
        .padding({ left: 13, right: 13 }).onChange(onValueChange)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  AddParcelForm() {
    Column({ space: 17 }) {
      Row() {
        Column({ space: 4 }) {
          Text(this.editingParcelId ? "修改包裹" : "添加包裹").fontSize(22).fontWeight(FontWeight.Bold).fontColor('#17233D')
          Text("填写包裹信息，带 * 的项目为必填").fontSize(13).fontColor('#7A8499')
        }.alignItems(HorizontalAlign.Start)
        Blank()
        Button('x').width(36).height(36).fontSize(22).fontColor('#64708A').backgroundColor('#F1F4F9').borderRadius(18)
          .onClick(() => { this.closeAddForm(); })
      }.width('100%')

      if (!this.editingParcelId) {
        Column({ space: 7 }) {
          Text("智能识别（粘贴整条短信）").fontSize(14).fontWeight(FontWeight.Medium).fontColor('#2878FF')
          TextArea({ text: this.smartInput, placeholder: "例如: 您的包裹已到东区菜鸟驿站, 取件码 A10286..." })
            .width('100%').height(80).fontSize(14).backgroundColor('#EAF2FF').borderRadius(10).padding(10)
            .onChange((value: string) => {
              this.smartInput = value;
              this.isSmartMode = value.trim().length > 0;
              const result: ParsedParcelInfo = parseParcelMessage(value);
              if (result.code) this.pickupCodeInput = result.code;
              if (result.station) this.stationNameInput = result.station;
              if (result.courier) this.courierNameInput = result.courier;
            })
        }.width('100%').alignItems(HorizontalAlign.Start)
      }

      if (!this.isSmartMode) {
        if (!this.editingParcelId) { Divider().color('#EEF1F6').margin({ top: 5, bottom: 5 }) }
        this.FormField('快递公司', '例如: 中通快递', this.courierNameInput, false, (value: string) => {
          this.courierNameInput = value;
        })
        this.FormField('取件码', '请输入取件码', this.pickupCodeInput, true, (value: string) => {
          this.pickupCodeInput = value; this.validationMessage = '';
        })
        this.FormField('快递站点', '例如: 东区菜鸟驿站', this.stationNameInput, true, (value: string) => {
          this.stationNameInput = value; this.validationMessage = '';
        })
        this.FormField('送达时间', '格式: 2026-11-28 20:30', this.arrivalTimeInput, false, (value: string) => {
          this.arrivalTimeInput = value;
        })
      }

      if (this.validationMessage.length > 0) {
        Text(this.validationMessage).width('100%').fontSize(13).fontColor('#D9485F')
      }

      Row({ space: 12 }) {
        Button('取消').layoutWeight(1).height(46).fontSize(15).fontColor('#4E5B73').backgroundColor('#EEF2F7').borderRadius(12)
          .onClick(() => { this.closeAddForm(); })
        Button(this.editingParcelId ? '保存修改' : '确认添加').layoutWeight(1).height(46).fontSize(15)
          .fontColor(Color.White).backgroundColor('#2878FF').borderRadius(12)
          .onClick(() => { this.addParcel(); })
      }.width('100%').margin({ top: 3 })
    }
    .width('90%').constraintSize({ maxWidth: 420 }).padding(22).backgroundColor(Color.White).borderRadius(20)
    .shadow({ radius: 24, color: '#25314D33', offsetX: 0, offsetY: 8 })
  }

  @Builder
  PickedUpRecordCard(parcel: ParcelInfo) {
    Column({ space: 13 }) {
      Row() {
        Text(parcel.courierName).fontSize(16).fontWeight(FontWeight.Medium).fontColor('#17233D')
        Blank()
        Text("已取件").fontSize(12).fontWeight(FontWeight.Medium).fontColor('#28A06A')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor('#E8F7F0').borderRadius(13)
      }.width('100%')

      Row({ space: 8 }) {
        Text("取件码").fontSize(13).fontColor('#7A8499')
        Text(parcel.pickupCode).fontSize(19).fontWeight(FontWeight.Bold).fontColor('#34405A')
      }.width('100%')

      Divider().color('#EEF1F6')

      Row() {
        Column({ space: 4 }) {
          Text(parcel.stationName).fontSize(13).fontColor('#56627A')
          if (parcel.pickupTime) {
            Text(`取件时间: ${parcel.pickupTime}`).fontSize(12).fontColor('#8A93A5')
          }
        }.alignItems(HorizontalAlign.Start)
        Blank()

        Row({ space: 8 }) {
          Button('删除').height(28).fontSize(12).fontColor('#D9485F').backgroundColor('#FFF0F2')
            .borderRadius(14).padding({ left: 12, right: 12 })
            .onClick(() => { this.deleteParcel(parcel.id); })

          Button('撤回').height(28).fontSize(12).fontColor('#2878FF').backgroundColor('#EAF2FF')
            .borderRadius(14).padding({ left: 12, right: 12 })
            .onClick(() => { this.undoPickedUp(parcel.id); })
        }
      }.width('100%')
    }
    .width('100%').padding(16).backgroundColor(Color.White).borderRadius(14)
    .shadow({ radius: 10, color: '#0D1D3D0F', offsetX: 0, offsetY: 4 })
  }

  @Builder
  PickedUpContent() {
    Column() {
      Column({ space: 4 }) {
        Text('已取件记录').fontSize(25).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Text(`共 ${this.pickedUpParcels.length} 条记录`).fontSize(13).fontColor('#7A8499')
      }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 20, right: 20, top: 18, bottom: 16 })

      this.StorageNotice()

      if (this.pickedUpParcels.length === 0) {
        Column({ space: 12 }) {
          Text('').fontSize(42).fontColor('#B7C7E5')
          Text('还没有已取件记录').fontSize(17).fontWeight(FontWeight.Medium).fontColor('#56627A')
          Text('在首页将包裹标记为已取件后，会显示在这里').fontSize(13).fontColor('#929BAD').textAlign(TextAlign.Center)
        }.layoutWeight(1).width('100%').justifyContent(FlexAlign.Center).padding({ left: 36, right: 36, bottom: 50 })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            ForEach(this.pickedUpParcels, (parcel: ParcelInfo) => {
              this.PickedUpRecordCard(parcel)
            }, (parcel: ParcelInfo) => parcel.id)
          }.width('100%').padding({ left: 20, right: 20, top: 6, bottom: 18 })
        }.layoutWeight(1).width('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      }
      this.BottomNavigation()
    }.width('100%').height('100%').backgroundColor('#F5F8FC')
  }

  @Builder
  HomeContent() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('校园取件助手').fontSize(25).fontWeight(FontWeight.Bold).fontColor('#17233D')
          Text('轻松管理你的校园包裹').fontSize(13).fontColor('#7A8499')
        }.alignItems(HorizontalAlign.Start)
        Blank()
        Button('+ 添加包裹').fontSize(14).fontWeight(FontWeight.Medium).fontColor(Color.White).backgroundColor('#2878FF')
          .borderRadius(20).height(40).padding({ left: 16, right: 16 }).enabled(this.isStorageReady)
          .onClick(() => { this.openAddForm(); })
      }.width('100%').padding({ left: 20, right: 20, top: 18, bottom: 14 }).backgroundColor('#F5F8FC')

      this.StorageNotice()

      Scroll() {
        Column({ space: 22 }) {
          Column({ space: 6 }) {
            Text("待取包裹").fontSize(14).fontColor('#17233D')
            Row({ space: 8 }) {
              Text(`${this.pendingCount}`).fontSize(42).fontWeight(FontWeight.Bold).fontColor('#17233D')
              Text("件").fontSize(17).fontWeight(FontWeight.Medium).fontColor('#34405A').margin({ top: 14 })
            }
          }.width('100%').alignItems(HorizontalAlign.Start).padding(20)
          .backgroundImage($r('app.media.topUI')).backgroundImageSize(ImageSize.Cover).borderRadius(18)

          if (this.pendingCount === 0) {
            Column() {
              Text('暂无待取包裹信息').fontSize(14).fontColor('#8D96A8')
            }.width('100%').height(120).justifyContent(FlexAlign.Center).backgroundColor(Color.White).borderRadius(14)
          }

          ForEach(this.parcelGroups, (group: ParcelGroup) => {
            this.StationSection(group)
          }, (group: ParcelGroup) => group.stationName)

          Blank().height(4)
        }.width('100%').padding({ left: 20, right: 20, top: 8, bottom: 18 })
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)

      this.BottomNavigation()
    }.width('100%').height('100%').backgroundColor('#F5F8FC')
  }

  @Builder
  ProfileContent() {
    Column() {
      Column({ space: 4 }) {
        Text('我的').fontSize(25).fontWeight(FontWeight.Bold).fontColor('#17233D')
        Text('个人信息与设置').fontSize(13).fontColor('#7A8499')
      }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 20, right: 20, top: 18, bottom: 16 })

      Column() {
        Row() {
          Image($r('app.media.ic_station'))
            .width(24)
            .height(24)
            .fillColor('#2878FF')
            .margin({ right: 12 })

          Column({ space: 4 }) {
            Text('驿站地址管理').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#17233D')
            Text('添加常去的取件驿站，到达可提醒').fontSize(12).fontColor('#7A8499')
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)

          Text('>').fontSize(16).fontColor('#A3ABBA')
        }
        .width('100%').padding(20).backgroundColor(Color.White).borderRadius(14)
        .onClick(() => {
          this.showAddStationForm = true;
        })
      }.padding({ left: 20, right: 20 })

      Blank()
      this.BottomNavigation()
    }.width('100%').height('100%').backgroundColor('#F5F8FC')
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.currentTab === 0) {
          this.HomeContent()
        } else if (this.currentTab === 1) {
          this.PickedUpContent()
        } else {
          this.ProfileContent()
        }

        if (this.showAddForm) {
          Column() {
            this.AddParcelForm()
          }
          .width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor('#66000000')
          .onClick(() => { this.showAddForm = false; }) // 点击遮罩关闭
        }
        if (this.showStationForm) {
          Column() {
            this.StationManageForm()
          }
          .width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor('#66000000')
          .onClick(() => { this.showStationForm = false; }) // 点击遮罩关闭
        }

        if (this.showAddStationForm) {
          Column() {
            this.AddStationAddressForm()
          }
          .width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor('#66000000')
          .onClick(() => { this.showAddStationForm = false; }) // 点击遮罩关闭
        }
      }.width('100%').height('100%')

      if (this.showArrivalBanner) {
        this.ArrivalBanner()
      }
    }
    .width('100%')
    .height('100%')
  }
}
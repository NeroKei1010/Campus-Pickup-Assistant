interface ParcelInfo {
  station: string;
  company: string;
  pickupCode: string;
  arrivalTime: string;
}

interface ParcelGroup {
  station: string;
  parcels: ParcelInfo[];
}

@Entry
@Component
struct Index {
  private readonly parcelGroups: ParcelGroup[] = [
    {
      station: '东区菜鸟驿站',
      parcels: [
        {
          station: '东区菜鸟驿站',
          company: '中通快递',
          pickupCode: 'A10286',
          arrivalTime: '今天 10:30'
        },
        {
          station: '东区菜鸟驿站',
          company: '圆通速递',
          pickupCode: 'B58321',
          arrivalTime: '昨天 16:20'
        }
      ]
    },
    {
      station: '西区快递中心',
      parcels: [
        {
          station: '西区快递中心',
          company: '韵达快递',
          pickupCode: 'C72915',
          arrivalTime: '昨天 11:05'
        }
      ]
    }
  ];

  private readonly pendingCount: number = 3;

  @Builder
  ParcelCard(parcel: ParcelInfo) {
    Column({ space: 14 }) {
      Row() {
        Text(parcel.company)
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
  StationSection(group: ParcelGroup) {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text('●')
          .fontSize(10)
          .fontColor('#2878FF')

        Text(group.station)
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
      }, (parcel: ParcelInfo) => parcel.pickupCode)
    }
    .width('100%')
  }

  @Builder
  NavigationItem(icon: string, label: string, selected: boolean) {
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
  }

  build() {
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
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18, bottom: 14 })
      .backgroundColor('#F5F8FC')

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
          }, (group: ParcelGroup) => group.station)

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

      Divider()
        .color('#E8EDF5')

      Row() {
        this.NavigationItem('⌂', '首页', true)
        this.NavigationItem('✓', '已取件', false)
        this.NavigationItem('●', '我的', false)
      }
      .width('100%')
      .height(64)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.White)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F8FC')
  }
}

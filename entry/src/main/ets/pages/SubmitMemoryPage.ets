import { DeviceAdapter, DeviceType } from '../utils/DeviceAdapter';
import router from '@ohos.router';

/**
 * 提交记忆页面
 * 用于埋藏新的图文/语音记忆
 */
@Entry
@Component
struct SubmitMemoryPage {
  @State private deviceAdapter: DeviceAdapter = DeviceAdapter.getInstance();
  @State private memoryContent: string = '';
  @State private selectedLocation: string = '当前位置';

  aboutToAppear(): void {
    this.initDeviceAdapter();
  }

  private initDeviceAdapter(): void {
    const screenWidth = 360;
    this.deviceAdapter.setScreenSize(screenWidth, 640);
    
    if (screenWidth < 200) {
      this.deviceAdapter.setDeviceType(DeviceType.WATCH);
    } else if (screenWidth > 600) {
      this.deviceAdapter.setDeviceType(DeviceType.TABLET);
    } else {
      this.deviceAdapter.setDeviceType(DeviceType.PHONE);
    }
  }

  build() {
    if (this.deviceAdapter.isWatch()) {
      this.buildWatchLayout();
    } else {
      this.buildStandardLayout();
    }
  }

  @Builder
  buildWatchLayout(): void {
    Column() {
      Text($r('app.string.submit_memory_title'))
        .fontSize(this.deviceAdapter.getAdaptiveFontSize(16))
        .fontWeight(FontWeight.Bold)

      TextInput({ placeholder: '记录心情...' })
        .width('90%')
        .height(40)
        .margin({ top: 16 })
        .onChange((value: string) => {
          this.memoryContent = value;
        })

      Button('保存')
        .width('80%')
        .height(36)
        .backgroundColor($r('app.color.primary_color'))
        .margin({ top: 16 })
        .onClick(() => {
          router.back();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.background_color'))
  }

  @Builder
  buildStandardLayout(): void {
    Column() {
      Row() {
        Button({ type: ButtonType.Circle }) {
          Text('←').fontSize(20)
        }
        .width(36)
        .height(36)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          router.back();
        })

        Text($r('app.string.submit_memory_title'))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(36)
      }
      .width('100%')
      .padding(12)
      .backgroundColor(Color.White)

      Scroll() {
        Column() {
          Column() {
            Row() {
              Text('📍').fontSize(20)
              Text(this.selectedLocation)
                .fontSize(14)
                .margin({ left: 8 })
                .layoutWeight(1)
              Text('修改')
                .fontSize(14)
                .fontColor($r('app.color.primary_color'))
            }
            .width('100%')
            .padding(12)
          }
          .width('100%')
          .backgroundColor(Color.White)
          .borderRadius(8)
          .margin({ bottom: 16 })

          TextArea({ placeholder: '写下你的记忆...' })
            .width('100%')
            .height(120)
            .backgroundColor(Color.White)
            .borderRadius(8)
            .padding(12)
            .onChange((value: string) => {
              this.memoryContent = value;
            })

          Column() {
            Text('添加附件')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 })

            Row() {
              Column() {
                Text('📷').fontSize(28)
                Text('拍照').fontSize(12).margin({ top: 4 })
              }
              .width(80)
              .height(80)
              .justifyContent(FlexAlign.Center)
              .backgroundColor($r('app.color.background_color'))
              .borderRadius(8)

              Column() {
                Text('🎤').fontSize(28)
                Text('录音').fontSize(12).margin({ top: 4 })
              }
              .width(80)
              .height(80)
              .justifyContent(FlexAlign.Center)
              .backgroundColor($r('app.color.background_color'))
              .borderRadius(8)

              Column() {
                Text('🖼️').fontSize(28)
                Text('相册').fontSize(12).margin({ top: 4 })
              }
              .width(80)
              .height(80)
              .justifyContent(FlexAlign.Center)
              .backgroundColor($r('app.color.background_color'))
              .borderRadius(8)
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceEvenly)
          }
          .width('100%')
          .backgroundColor(Color.White)
          .borderRadius(8)
          .padding(16)
          .margin({ top: 16, bottom: 16 })

          Button('埋藏记忆')
            .width('100%')
            .height(48)
            .fontSize(16)
            .backgroundColor($r('app.color.primary_color'))
            .onClick(() => {
              router.back();
            })
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_color'))
  }
}

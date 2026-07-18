import formBindingData from '@ohos.app.form.formBindingData';
import { WidgetDisplayData, WidgetState, WidgetMemoryData } from '../model/WidgetDataModel';
import { WidgetUtils } from '../utils/WidgetUtils';

/**
 * 记忆卡片 - 2x2 简洁版
 * 显示附近500米范围内权重最高的记忆摘要
 */
@Entry
@Component
struct MemoryWidgetSmall {
  // 卡片数据（由FormProvider提供）
  @LocalStorageProp('state') state: WidgetState = WidgetState.LOADING;
  @LocalStorageProp('memory') memory: WidgetMemoryData | undefined = undefined;
  @LocalStorageProp('lastUpdateTime') lastUpdateTime: number = 0;
  @LocalStorageProp('errorMessage') errorMessage: string = '';
  
  // 主题颜色
  @State private primaryColor: string = '#89C2FF';
  @State private textColor: string = '#FFFFFF';
  @State private bgColor: string = '#2C2C34';
  @State private cardBgColor: string = '#3A3A44';
  
  private widgetUtils: WidgetUtils = WidgetUtils.getInstance();
  
  build() {
    Column() {
      // 根据状态显示不同内容
      if (this.state === WidgetState.LOADING) {
        this.buildLoadingContent();
      } else if (this.state === WidgetState.LOCATING) {
        this.buildLocatingContent();
      } else if (this.state === WidgetState.HAS_DATA && this.memory !== undefined) {
        this.buildMemoryContent();
      } else if (this.state === WidgetState.NO_DATA) {
        this.buildNoDataContent();
      } else {
        this.buildErrorContent();
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.bgColor)
    .borderRadius(16)
    .padding(12)
  }
  
  /**
   * 加载中状态
   */
  @Builder
  buildLoadingContent() {
    Column() {
      LoadingProgress()
        .width(32)
        .height(32)
        .color(this.primaryColor)
      
      Text('加载中...')
        .fontSize(12)
        .fontColor(this.textColor)
        .margin({ top: 8 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  /**
   * 定位中状态
   */
  @Builder
  buildLocatingContent() {
    Column() {
      Text('📍')
        .fontSize(32)
      
      Text('正在获取位置...')
        .fontSize(12)
        .fontColor(this.textColor)
        .margin({ top: 8 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  /**
   * 有记忆数据状态
   */
  @Builder
  buildMemoryContent() {
    Column() {
      // 顶部：记忆类型图标
      Row() {
        Text(this.widgetUtils.getMemoryTypeIcon(this.memory!.memoryType))
          .fontSize(20)
        
        Blank()
        
        // 权重标识
        Text(`${this.memory!.weight.toFixed(1)}`)
          .fontSize(10)
          .fontColor(this.primaryColor)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .margin({ bottom: 8 })
      
      // 中间：记忆摘要
      Text(this.memory!.summary)
        .fontSize(14)
        .fontColor(this.textColor)
        .fontWeight(FontWeight.Medium)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .layoutWeight(1)
      
      // 底部：距离和时间
      Column() {
        Text(this.widgetUtils.formatDistance(this.memory!.distance))
          .fontSize(10)
          .fontColor(this.primaryColor)
        
        Text(`来自 ${this.memory!.buriedTime}`)
          .fontSize(10)
          .fontColor('#999999')
          .margin({ top: 4 })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .onClick(() => {
      this.onCardClick();
    })
  }
  
  /**
   * 无数据状态
   */
  @Builder
  buildNoDataContent() {
    Column() {
      Text('📝')
        .fontSize(32)
      
      Text('附近暂无记忆')
        .fontSize(12)
        .fontColor(this.textColor)
        .margin({ top: 8 })
      
      Text('去创建第一条吧')
        .fontSize(10)
        .fontColor('#999999')
        .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.onCardClick();
    })
  }
  
  /**
   * 错误状态
   */
  @Builder
  buildErrorContent() {
    Column() {
      Text('⚠️')
        .fontSize(32)
      
      Text(this.errorMessage || '加载失败')
        .fontSize(12)
        .fontColor(this.textColor)
        .margin({ top: 8 })
      
      Text('点击重试')
        .fontSize(10)
        .fontColor(this.primaryColor)
        .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.onRefreshClick();
    })
  }
  
  /**
   * 卡片点击事件
   * 跳转到App的AR体验页面或应用市场
   */
  private onCardClick(): void {
    // TODO: 使用postCardAction触发跳转
    // 如果已安装App，跳转到AR页面
    // 如果未安装App，跳转到应用市场
    
    if (this.memory !== undefined) {
      // 跳转到AR体验页面，并定位到该记忆
      console.info('[MemoryWidgetSmall] Navigate to AR page with memoryId:', this.memory.memoryId);
      
      // 使用postCardAction发送路由事件
      // postCardAction(this, {
      //   action: 'router',
      //   abilityName: 'EntryAbility',
      //   params: {
      //     targetPage: 'pages/ARExperiencePage',
      //     memoryId: this.memory.memoryId,
      //     latitude: this.memory.latitude,
      //     longitude: this.memory.longitude
      //   }
      // });
    } else {
      // 跳转到创建记忆页面
      console.info('[MemoryWidgetSmall] Navigate to create memory page');
      
      // postCardAction(this, {
      //   action: 'router',
      //   abilityName: 'EntryAbility',
      //   params: {
      //     targetPage: 'pages/CreateMemoryPage'
      //   }
      // });
    }
  }
  
  /**
   * 刷新按钮点击事件
   */
  private onRefreshClick(): void {
    console.info('[MemoryWidgetSmall] Refresh clicked');
    
    // 使用postCardAction发送消息事件
    // postCardAction(this, {
    //   action: 'message',
    //   params: {
    //     message: 'refresh'
    //   }
    // });
  }
}

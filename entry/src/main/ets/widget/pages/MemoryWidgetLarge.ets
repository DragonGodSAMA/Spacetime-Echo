import formBindingData from '@ohos.app.form.formBindingData';
import { WidgetDisplayData, WidgetState, WidgetMemoryData } from '../model/WidgetDataModel';
import { WidgetUtils } from '../utils/WidgetUtils';

/**
 * 记忆卡片 - 4x4 详细版
 * 显示附近500米范围内权重最高的记忆详细信息
 */
@Entry
@Component
struct MemoryWidgetLarge {
  // 卡片数据（由FormProvider提供）
  @LocalStorageProp('state') state: WidgetState = WidgetState.LOADING;
  @LocalStorageProp('memory') memory: WidgetMemoryData | undefined = undefined;
  @LocalStorageProp('lastUpdateTime') lastUpdateTime: number = 0;
  @LocalStorageProp('errorMessage') errorMessage: string = '';
  
  // 主题颜色
  @State private primaryColor: string = '#89C2FF';
  @State private accentColor: string = '#FFB84D';
  @State private textColor: string = '#FFFFFF';
  @State private textSecondaryColor: string = '#CCCCCC';
  @State private bgColor: string = '#2C2C34';
  @State private cardBgColor: string = '#3A3A44';
  @State private glassBgColor: string = 'rgba(255, 255, 255, 0.1)';
  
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
    .borderRadius(24)
    .padding(16)
  }
  
  /**
   * 加载中状态
   */
  @Builder
  buildLoadingContent() {
    Column() {
      LoadingProgress()
        .width(48)
        .height(48)
        .color(this.primaryColor)
      
      Text('正在加载附近记忆...')
        .fontSize(14)
        .fontColor(this.textColor)
        .margin({ top: 16 })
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
        .fontSize(48)
      
      Text('正在获取您的位置...')
        .fontSize(14)
        .fontColor(this.textColor)
        .margin({ top: 16 })
      
      Text('请确保已开启定位服务')
        .fontSize(12)
        .fontColor(this.textSecondaryColor)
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
      // 顶部：标题栏
      Row() {
        Text('时空回声')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.textColor)
        
        Blank()
        
        // 刷新按钮
        Button() {
          Text('🔄')
            .fontSize(16)
        }
        .width(32)
        .height(32)
        .backgroundColor(this.glassBgColor)
        .borderRadius(16)
        .onClick(() => {
          this.onRefreshClick();
        })
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 记忆类型和权重
      Row() {
        // 记忆类型图标和名称
        Row() {
          Text(this.widgetUtils.getMemoryTypeIcon(this.memory!.memoryType))
            .fontSize(20)
          
          Text(this.widgetUtils.getMemoryTypeName(this.memory!.memoryType))
            .fontSize(12)
            .fontColor(this.primaryColor)
            .margin({ left: 8 })
        }
        
        Blank()
        
        // 权重评分
        Row() {
          Text('⭐')
            .fontSize(14)
          
          Text(`${this.memory!.weight.toFixed(1)}`)
            .fontSize(14)
            .fontColor(this.accentColor)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 4 })
        }
      }
      .width('100%')
      .margin({ bottom: 12 })
      
      // 记忆摘要卡片
      Column() {
        Text(this.memory!.summary)
          .fontSize(16)
          .fontColor(this.textColor)
          .fontWeight(FontWeight.Medium)
          .maxLines(4)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .width('100%')
      .padding(16)
      .borderRadius(16)
      .backgroundColor(this.glassBgColor)
      .margin({ bottom: 16 })
      
      // 距离和时间信息
      Row() {
        // 距离
        Column() {
          Text('📍')
            .fontSize(20)
          
          Text(this.widgetUtils.formatDistance(this.memory!.distance))
            .fontSize(12)
            .fontColor(this.primaryColor)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        
        // 分隔线
        Divider()
          .vertical(true)
          .height(40)
          .color('#444444')
        
        // 埋藏时间
        Column() {
          Text('📅')
            .fontSize(20)
          
          Text(`来自 ${this.memory!.buriedTime}`)
            .fontSize(12)
            .fontColor(this.textSecondaryColor)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 附件标识
      Row() {
        if (this.memory!.hasImage) {
          Row() {
            Text('🖼️')
              .fontSize(14)
            
            Text('有图片')
              .fontSize(10)
              .fontColor(this.textSecondaryColor)
              .margin({ left: 4 })
          }
          .margin({ right: 16 })
        }
        
        if (this.memory!.hasVoice) {
          Row() {
            Text('🎤')
              .fontSize(14)
            
            Text('有语音')
              .fontSize(10)
              .fontColor(this.textSecondaryColor)
              .margin({ left: 4 })
          }
        }
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 底部：查看详情按钮
      Button('查看详情')
        .width('100%')
        .height(40)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor(this.primaryColor)
        .borderRadius(20)
        .onClick(() => {
          this.onCardClick();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }
  
  /**
   * 无数据状态
   */
  @Builder
  buildNoDataContent() {
    Column() {
      Text('📝')
        .fontSize(48)
      
      Text('附近暂无记忆')
        .fontSize(16)
        .fontColor(this.textColor)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 16 })
      
      Text('500米范围内没有找到记忆')
        .fontSize(12)
        .fontColor(this.textSecondaryColor)
        .margin({ top: 8 })
      
      Button('创建第一条记忆')
        .width('80%')
        .height(40)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor(this.primaryColor)
        .borderRadius(20)
        .margin({ top: 24 })
        .onClick(() => {
          this.onCardClick();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  /**
   * 错误状态
   */
  @Builder
  buildErrorContent() {
    Column() {
      Text('⚠️')
        .fontSize(48)
      
      Text(this.errorMessage || '加载失败')
        .fontSize(16)
        .fontColor(this.textColor)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 16 })
      
      Text('请检查网络连接或稍后重试')
        .fontSize(12)
        .fontColor(this.textSecondaryColor)
        .margin({ top: 8 })
      
      Button('重试')
        .width('60%')
        .height(40)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor(this.primaryColor)
        .borderRadius(20)
        .margin({ top: 24 })
        .onClick(() => {
          this.onRefreshClick();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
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
      console.info('[MemoryWidgetLarge] Navigate to AR page with memoryId:', this.memory.memoryId);
      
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
      console.info('[MemoryWidgetLarge] Navigate to create memory page');
      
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
    console.info('[MemoryWidgetLarge] Refresh clicked');
    
    // 使用postCardAction发送消息事件
    // postCardAction(this, {
    //   action: 'message',
    //   params: {
    //     message: 'refresh'
    //   }
    // });
  }
}

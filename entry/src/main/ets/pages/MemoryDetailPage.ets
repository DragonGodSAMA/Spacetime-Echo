import router from '@ohos.router';
import { MemoryModel, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { MiniMapPreview } from '../components/MiniMapPreview';
import { ImageCarousel } from '../components/ImageCarousel';
import { VoicePlayer } from '../components/VoicePlayer';
import { InteractionButtons } from '../components/InteractionButtons';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * 记忆详情页面
 * 显示记忆的完整信息，包括位置、时间、内容、媒体和互动
 */
@Entry
@Component
struct MemoryDetailPage {
  @State memory: MemoryModel | null = null;
  @State isLoading: boolean = true;
  @State likeCount: number = 0;
  @State thankCount: number = 0;
  @State dynamicWeight: number = 1.0;
  
  private database: MemoryDatabase | null = null;
  private memoryId: string = '';
  
  async aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, Object>;
    if (params && params['memoryId']) {
      this.memoryId = params['memoryId'] as string;
    }
    
    // 初始化数据库
    const context = getContext(this);
    this.database = MemoryDatabase.getInstance(context);
    await this.database.initialize();
    
    // 加载记忆详情
    await this.loadMemoryDetail();
  }
  
  build() {
    Column() {
      if (this.isLoading) {
        // 加载中
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color('#4A90E2')
          
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.memory) {
        // 内容区域（可滚动）
        Scroll() {
          Column() {
            // 顶部：小地图预览 + 埋藏时间
            Row() {
              MiniMapPreview({
                location: this.memory.location,
                buriedTime: this.memory.createdAt,
                mapWidth: 180,
                mapHeight: 140
              })
              
              Blank().layoutWeight(1)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16 })
            .alignItems(VerticalAlign.Top)
            
            // 分隔线
            Divider()
              .width('90%')
              .color('#E0E0E0')
              .margin({ top: 16, bottom: 16 })
            
            // 中间区域：文字内容
            Column() {
              Text(this.memory.description)
                .fontSize(20)
                .fontColor('#333333')
                .lineHeight(32)
                .padding({ left: 24, right: 24 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .margin({ top: 8, bottom: 24 })
            
            // 图片轮播
            Column() {
              ImageCarousel({
                imagePaths: this.getImagePaths()
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 24 })
            
            // 语音播放条
            Column() {
              VoicePlayer({
                voicePath: this.memory.voicePath
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 24 })
            
            // 分隔线
            Divider()
              .width('90%')
              .color('#E0E0E0')
              .margin({ bottom: 24 })
            
            // 互动按钮区域
            Column() {
              InteractionButtons({
                likeCount: $likeCount,
                thankCount: $thankCount,
                dynamicWeight: $dynamicWeight
              })
            }
            .width('100%')
            .margin({ bottom: 32 })
            
            // 底部：AR时空重现按钮
            Column() {
              Button() {
                Row() {
                  Text('✨')
                    .fontSize(24)
                  
                  Text('开启 AR 时空重现')
                    .fontSize(18)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                    .margin({ left: 12 })
                }
              }
              .width('90%')
              .height(60)
              .linearGradient({
                angle: 135,
                colors: [['#667eea', 0.0], ['#764ba2', 1.0]]
              })
              .borderRadius(30)
              .shadow({
                radius: 8,
                color: '#667eea80',
                offsetX: 0,
                offsetY: 4
              })
              .onClick(() => {
                this.navigateToAR();
              })
            }
            .width('100%')
            .padding({ bottom: 32 })
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      } else {
        // 记忆不存在
        Column() {
          Text('😢')
            .fontSize(64)
          
          Text('记忆不存在')
            .fontSize(20)
            .fontColor('#999999')
            .margin({ top: 16 })
          
          Button('返回')
            .margin({ top: 24 })
            .onClick(() => {
              router.back();
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }
      
      // 底部导航栏
      BottomNavBar({ currentTab: 0 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FAFAFA')
  }
  
  /**
   * 加载记忆详情
   */
  private async loadMemoryDetail(): Promise<void> {
    if (!this.database || !this.memoryId) {
      this.isLoading = false;
      return;
    }
    
    try {
      const memory = await this.database.queryMemoryById(this.memoryId);
      if (memory) {
        this.memory = memory;
        this.likeCount = memory.interaction.likeCount;
        this.thankCount = memory.interaction.thankCount;
        this.dynamicWeight = memory.interaction.dynamicWeight;
      }
    } catch (error) {
      console.error(`[MemoryDetail] Failed to load memory: ${error}`);
    } finally {
      this.isLoading = false;
    }
  }
  
  /**
   * 获取图片路径数组
   */
  private getImagePaths(): string[] {
    if (!this.memory || !this.memory.imagePath) {
      return [];
    }
    
    // 如果是多张图片，用逗号分隔
    if (this.memory.imagePath.includes(',')) {
      return this.memory.imagePath.split(',').map((path: string) => path.trim());
    }
    
    return [this.memory.imagePath];
  }
  
  /**
   * 导航到AR体验页面
   */
  private navigateToAR(): void {
    router.pushUrl({
      url: 'pages/ARExperiencePage',
      params: {
        memoryId: this.memoryId
      }
    }).catch((error: Error) => {
      console.error(`[MemoryDetail] Failed to navigate to AR: ${error}`);
    });
  }
}

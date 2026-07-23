/**
 * ============================================================
 *  时空回响 · 我的页面（Profile）
 *  显示用户创建的回忆列表
 *  包含设置按钮，跳转到主题设置页面
 * ============================================================
 */

import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';
import { MemoryModel, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { BottomNavBar } from '../components/BottomNavBar';

@Entry
@Component
struct ProfilePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private myMemories: MemoryModel[] = [];
  @State private isLoading: boolean = true;
  
  private themeManager: ThemeManager = ThemeManager.getInstance();
  private memoryDb: MemoryDatabase = MemoryDatabase.getInstance();
  private themeListener: () => void = (): void => {};

  async aboutToAppear(): Promise<void> {
    // 加载我的回忆
    await this.loadMyMemories();
    
    // 监听主题变化
    this.themeListener = (): void => {
      this.colors = this.themeManager.getColors();
    };
    this.themeManager.addListener(this.themeListener);
  }

  aboutToDisappear(): void {
    this.themeManager.removeListener(this.themeListener);
  }

  /**
   * 加载我创建的回忆
   */
  private async loadMyMemories(): Promise<void> {
    try {
      this.isLoading = true;
      
      // 获取所有记忆（实际应用中应该根据userId筛选）
      const allMemories: MemoryModel[] = await this.memoryDb.getAllMemories();
      
      // 按创建时间倒序排列
      this.myMemories = allMemories.sort((a: MemoryModel, b: MemoryModel): number => {
        const timeA: number = a.createdAt || 0;
        const timeB: number = b.createdAt || 0;
        return timeB - timeA;
      });
      
      this.isLoading = false;
    } catch (error) {
      console.error('加载我的回忆失败:', error);
      this.isLoading = false;
      prompt.showToast({
        message: '加载失败，请重试',
        duration: 2000
      });
    }
  }

  /**
   * 跳转到记忆详情
   */
  private navigateToDetail(memory: MemoryModel): void {
    router.pushUrl({
      url: 'pages/MemoryDetailPage',
      params: {
        memoryId: memory.id
      }
    });
  }

  /**
   * 跳转到设置页面
   */
  private navigateToSettings(): void {
    router.pushUrl({
      url: 'pages/ThemeSettingsPage'
    });
  }

  /**
   * 获取记忆类型图标
   */
  private getMemoryTypeIcon(memory: MemoryModel): string {
    if (memory.qualityRating && memory.qualityRating.memoryType) {
      switch (memory.qualityRating.memoryType) {
        case MemoryType.EPIC:
          return '⭐';
        case MemoryType.COMMON:
          return '📍';
        case MemoryType.PENDING:
          return '⏳';
        default:
          return '📝';
      }
    }
    return '📝';
  }

  /**
   * 格式化时间
   */
  private formatTime(timestamp: number | undefined): string {
    if (!timestamp) return '未知时间';
    
    const date: Date = new Date(timestamp);
    const now: Date = new Date();
    const diff: number = now.getTime() - date.getTime();
    
    const minutes: number = Math.floor(diff / (1000 * 60));
    const hours: number = Math.floor(diff / (1000 * 60 * 60));
    const days: number = Math.floor(diff / (1000 * 60 * 60 * 24));
    
    if (minutes < 1) return '刚刚';
    if (minutes < 60) return `${minutes}分钟前`;
    if (hours < 24) return `${hours}小时前`;
    if (days < 7) return `${days}天前`;
    
    return `${date.getMonth() + 1}月${date.getDate()}日`;
  }

  build() {
    Column() {
      // 顶部导航栏
      this.NavigationBar()
      
      // 内容区域
      Column() {
        if (this.isLoading) {
          this.LoadingView()
        } else if (this.myMemories.length === 0) {
          this.EmptyView()
        } else {
          this.MemoryList()
        }
      }
      .width('100%')
      .layoutWeight(1)
      
      // 底部导航栏
      BottomNavBar({ currentTab: 4 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.background)
  }

  /**
   * 顶部导航栏
   */
  @Builder
  NavigationBar() {
    Row() {
      Text('我的回忆')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .layoutWeight(1)
      
      // 设置按钮
      Button() {
        Text('⚙️')
          .fontSize(24)
      }
      .width(44)
      .height(44)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.navigateToSettings();
      })
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 16 })
    .backgroundColor(this.colors.cardBackground)
  }

  /**
   * 加载视图
   */
  @Builder
  LoadingView() {
    Column() {
      LoadingProgress()
        .width(50)
        .height(50)
        .color(this.colors.primary)
      
      Text('加载中...')
        .fontSize(16)
        .fontColor(this.colors.textSecondary)
        .margin({ top: 16 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 空视图
   */
  @Builder
  EmptyView() {
    Column() {
      Text('🌟')
        .fontSize(64)
      
      Text('还没有创建回忆')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.colors.textPrimary)
        .margin({ top: 20 })
      
      Text('点击底部中央按钮创建第一个回忆')
        .fontSize(14)
        .fontColor(this.colors.textSecondary)
        .margin({ top: 8 })
      
      Button('创建回忆')
        .width(140)
        .height(44)
        .backgroundColor(this.colors.primary)
        .fontColor(Color.White)
        .borderRadius(22)
        .margin({ top: 24 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/CreateMemoryPage' });
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ bottom: 100 })
  }

  /**
   * 回忆列表
   */
  @Builder
  MemoryList() {
    Column() {
      // 统计信息
      Row() {
        Text(`共 ${this.myMemories.length} 个回忆`)
          .fontSize(14)
          .fontColor(this.colors.textSecondary)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 12 })
      
      // 列表
      List({ space: 12 }) {
        ForEach(this.myMemories, (memory: MemoryModel) => {
          ListItem() {
            this.MemoryCard(memory)
          }
          .onClick(() => {
            this.navigateToDetail(memory);
          })
        }, (memory: MemoryModel) => memory.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16, bottom: 16 })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 回忆卡片
   */
  @Builder
  MemoryCard(memory: MemoryModel) {
    Row() {
      // 缩略图
      if (memory.imagePath) {
        Image(memory.imagePath)
          .width(80)
          .height(80)
          .borderRadius(12)
          .objectFit(ImageFit.Cover)
      } else {
        Column() {
          Text(this.getMemoryTypeIcon(memory))
            .fontSize(32)
        }
        .width(80)
        .height(80)
        .borderRadius(12)
        .backgroundColor(this.colors.cardBackground)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      
      // 信息
      Column() {
        Text(memory.description || '无描述')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        
        Row() {
          Text(this.formatTime(memory.createdAt))
            .fontSize(12)
            .fontColor(this.colors.textSecondary)
          
          if (memory.location) {
            Text(' · ')
              .fontSize(12)
              .fontColor(this.colors.textSecondary)
            
            Text(`${memory.location.latitude.toFixed(4)}, ${memory.location.longitude.toFixed(4)}`)
              .fontSize(12)
              .fontColor(this.colors.textSecondary)
          }
        }
        .margin({ top: 8 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
      .justifyContent(FlexAlign.Start)
      
      // 箭头
      Text('›')
        .fontSize(24)
        .fontColor(this.colors.textSecondary)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.colors.cardBackground)
    .borderRadius(16)
    .shadow({
      radius: 8,
      color: '#1A000000',
      offsetX: 0,
      offsetY: 2
    })
  }
}

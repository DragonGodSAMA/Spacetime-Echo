/**
 * ============================================================
 *  时空回响 · 我的页面（Profile）
 *  显示用户创建的回忆列表
 *  包含设置按钮，可设置颜色显示模式
 * ============================================================
 */

import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme, ThemeType, ThemeMode, ThemeConfig } from '../theme/ThemeModel';
import { MemoryModel, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { BottomNavBar } from '../components/BottomNavBar';

@Entry
@Component
struct ProfilePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private myMemories: MemoryModel[] = [];
  @State private isLoading: boolean = true;
  @State private showSettings: boolean = false;
  @State private currentThemeMode: ThemeMode = ThemeMode.MANUAL;
  @State private currentThemeType: ThemeType = ThemeType.LIGHT;
  
  private themeManager: ThemeManager = ThemeManager.getInstance();
  private memoryDb: MemoryDatabase = MemoryDatabase.getInstance();
  private themeListener: () => void = (): void => {};

  async aboutToAppear(): Promise<void> {
    // 加载主题配置
    await this.loadThemeConfig();
    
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
   * 加载主题配置
   */
  private async loadThemeConfig(): Promise<void> {
    try {
      const config: ThemeConfig = this.themeManager.getConfig();
      this.currentThemeMode = config.themeMode;
      this.currentThemeType = config.currentTheme;
    } catch (error) {
      console.error('加载主题配置失败:', error);
    }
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
   * 切换主题类型
   */
  private async toggleThemeType(): Promise<void> {
    const newType: ThemeType = this.currentThemeType === ThemeType.LIGHT ? ThemeType.DARK : ThemeType.LIGHT;
    await this.themeManager.setTheme(newType);
    this.currentThemeType = newType;
    
    prompt.showToast({
      message: newType === ThemeType.LIGHT ? '已切换为浅色模式' : '已切换为深色模式',
      duration: 1500
    });
  }

  /**
   * 切换主题模式
   */
  private async changeThemeMode(mode: ThemeMode): Promise<void> {
    await this.themeManager.setThemeMode(mode);
    this.currentThemeMode = mode;
    
    let modeText: string = '';
    switch (mode) {
      case ThemeMode.MANUAL:
        modeText = '手动模式';
        break;
      case ThemeMode.AUTO_TIME:
        modeText = '按时间自动切换';
        break;
      case ThemeMode.FOLLOW_SYSTEM:
        modeText = '跟随系统';
        break;
    }
    
    prompt.showToast({
      message: `已切换为${modeText}`,
      duration: 1500
    });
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
    .bindSheet($$this.showSettings, this.SettingsSheet(), {
      height: 'auto',
      backgroundColor: Color.Transparent,
      dragBar: false
    })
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
        this.showSettings = true;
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

  /**
   * 设置面板
   */
  @Builder
  SettingsSheet() {
    Column() {
      // 标题
      Row() {
        Text('设置')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.colors.textPrimary)
          .layoutWeight(1)
        
        Button() {
          Text('✕')
            .fontSize(20)
            .fontColor(this.colors.textSecondary)
        }
        .width(32)
        .height(32)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.showSettings = false;
        })
      }
      .width('100%')
      .padding({ left: 20, right: 16, top: 16, bottom: 16 })
      
      Divider().color(this.colors.divider)
      
      // 主题模式设置
      Column() {
        Text('颜色显示模式')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
          .width('100%')
          .margin({ bottom: 12 })
        
        // 手动模式
        this.ThemeModeItem(
          '手动模式',
          '手动选择浅色或深色模式',
          ThemeMode.MANUAL
        )
        
        // 按时间自动切换
        this.ThemeModeItem(
          '按时间自动切换',
          '根据时间自动切换浅色/深色模式',
          ThemeMode.AUTO_TIME
        )
        
        // 跟随系统
        this.ThemeModeItem(
          '跟随系统',
          '跟随系统主题设置',
          ThemeMode.FOLLOW_SYSTEM
        )
      }
      .width('100%')
      .padding(20)
      .alignItems(HorizontalAlign.Start)
      
      Divider().color(this.colors.divider)
      
      // 手动切换主题类型（仅在手动模式下显示）
      if (this.currentThemeMode === ThemeMode.MANUAL) {
        Column() {
          Text('主题颜色')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.colors.textPrimary)
            .width('100%')
            .margin({ bottom: 12 })
          
          Row() {
            Text(this.currentThemeType === ThemeType.LIGHT ? '浅色模式' : '深色模式')
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
              .layoutWeight(1)
            
            Toggle({ type: ToggleType.Switch, isOn: this.currentThemeType === ThemeType.DARK })
              .selectedColor(this.colors.primary)
              .onChange((isOn: boolean) => {
                this.toggleThemeType();
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor(this.colors.cardBackground)
          .borderRadius(12)
        }
        .width('100%')
        .padding(20)
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .backgroundColor(this.colors.background)
    .borderRadius({ topLeft: 24, topRight: 24 })
  }

  /**
   * 主题模式选项
   */
  @Builder
  ThemeModeItem(title: string, description: string, mode: ThemeMode) {
    Row() {
      Column() {
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
        
        Text(description)
          .fontSize(12)
          .fontColor(this.colors.textSecondary)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      
      Radio({ value: mode, group: 'themeMode' })
        .checked(this.currentThemeMode === mode)
        .onChange((isChecked: boolean) => {
          if (isChecked) {
            this.changeThemeMode(mode);
          }
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.colors.cardBackground)
    .borderRadius(12)
    .margin({ top: 8 })
  }
}

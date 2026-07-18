import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme, ThemeType } from '../theme/ThemeModel';
import { BreakpointSystem, BreakpointType } from '../theme/BreakpointSystem';
import router from '@ohos.router';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { MemoryModel } from '../model/MemoryModel';

/**
 * 主页地图页面
 * 展示地图和附近的记忆点
 * 支持手表、手机、平板、PC自适应
 */
@Entry
@Component
struct MapHomePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  @State private currentLocation: string = '正在定位...';
  @State private nearbyMemories: MemoryModel[] = [];
  @State private isLoading: boolean = true;
  @State private selectedNavIndex: number = 0;
  @State private sidebarWidth: number = 0;
  
  private database: MemoryDatabase | null = null;
  
  aboutToAppear(): void {
    // 监听主题变化
    ThemeManager.getInstance().addListener(() => {
      this.colors = ThemeManager.getInstance().getColors();
    });
    
    // 监听断点变化
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
      this.sidebarWidth = BreakpointSystem.getInstance().getSidebarWidth();
    });
    
    // 初始化
    this.sidebarWidth = BreakpointSystem.getInstance().getSidebarWidth();
    this.initialize();
  }
  
  /**
   * 初始化
   */
  private async initialize(): Promise<void> {
    try {
      const context = getContext(this);
      this.database = MemoryDatabase.getInstance(context);
      await this.database.initialize();
      await this.loadNearbyMemories();
      this.isLoading = false;
    } catch (error) {
      console.error('[MapHomePage] Initialize failed:', error);
      this.isLoading = false;
    }
  }
  
  /**
   * 加载附近记忆
   */
  private async loadNearbyMemories(): Promise<void> {
    if (this.database === null) {
      return;
    }
    
    try {
      // TODO: 根据当前位置加载附近记忆
      const allMemories = await this.database.getAllMemories();
      this.nearbyMemories = allMemories.slice(0, 10); // 取前10个作为示例
    } catch (error) {
      console.error('[MapHomePage] Load memories failed:', error);
    }
  }
  
  build() {
    Column() {
      if (this.breakpoint === BreakpointType.XS) {
        // 手表布局
        this.buildWatchLayout();
      } else if (this.breakpoint === BreakpointType.SM) {
        // 手机布局
        this.buildPhoneLayout();
      } else {
        // 平板/PC布局
        this.buildTabletLayout();
      }
    }
    .width('100%')
    .height('100%')
  }
  
  /**
   * 手表布局（仅显示最近一条epic记忆摘要）
   */
  @Builder
  buildWatchLayout() {
    Column() {
      // 标题
      Text('时空回声')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .margin({ bottom: 16 })
      
      // 最近记忆卡片
      if (this.nearbyMemories.length > 0) {
        Column() {
          Text(this.nearbyMemories[0].description.substring(0, 20))
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.colors.textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          
          Text(this.nearbyMemories[0].description)
            .fontSize(12)
            .fontColor(this.colors.textSecondary)
            .margin({ top: 8 })
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('90%')
        .padding(12)
        .borderRadius(24)
        .backgroundColor(this.colors.glassBackground)
        .backdropBlur(20)
        .opacity(0.75)
      } else {
        Text('暂无记忆')
          .fontSize(14)
          .fontColor(this.colors.textSecondary)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(8)
    .backgroundColor(this.colors.background)
  }
  
  /**
   * 手机布局（底部导航栏，单列内容）
   */
  @Builder
  buildPhoneLayout() {
    Column() {
      // 顶部标题栏
      this.buildTitleBar();
      
      // 主内容区
      Column() {
        // 地图区域
        this.buildMapArea();
        
        // 记忆列表
        this.buildMemoryList();
      }
      .layoutWeight(1)
      
      // 底部导航栏
      this.buildBottomNavigation();
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.background)
  }
  
  /**
   * 平板/PC布局（左侧边栏 + 右侧内容）
   */
  @Builder
  buildTabletLayout() {
    Row() {
      // 左侧边栏
      this.buildSidebar();
      
      // 右侧内容区
      Column() {
        // 顶部标题栏
        this.buildTitleBar();
        
        // 主内容区
        Row() {
          // 地图区域
          this.buildMapArea();
          
          // 详情面板（仅大屏显示）
          if (this.breakpoint === BreakpointType.LG || this.breakpoint === BreakpointType.XL) {
            this.buildDetailPanel();
          }
        }
        .layoutWeight(1)
      }
      .layoutWeight(1)
      .backgroundColor(this.colors.background)
    }
    .width('100%')
    .height('100%')
  }
  
  /**
   * 构建标题栏
   */
  @Builder
  buildTitleBar() {
    Row() {
      // 应用图标和标题
      Row() {
        Stack() {
          Column()
            .width(36)
            .height(36)
            .borderRadius(18)
            .linearGradient({
              angle: 135,
              colors: [
                [this.colors.accent, 0],
                [this.colors.primary, 1]
              ]
            })
          
          Text('💭')
            .fontSize(18)
        }
        .width(36)
        .height(36)
        .margin({ right: 12 })
        
        Column() {
          Text('时空回响')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.colors.textPrimary)
          
          Text('跨越时空的情感共鸣')
            .fontSize(11)
            .fontColor(this.colors.textSecondary)
        }
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      
      // 右侧按钮组
      Row() {
        // 主题切换按钮
        Stack() {
          Column()
            .width(36)
            .height(36)
            .borderRadius(18)
            .backgroundColor(this.colors.glassBackground)
          
          Text(ThemeManager.getInstance().isDarkTheme() ? '🌙' : '☀️')
            .fontSize(18)
        }
        .width(36)
        .height(36)
        .onClick(() => {
          ThemeManager.getInstance().toggleTheme();
        })
        
        // 设置按钮
        Stack() {
          Column()
            .width(36)
            .height(36)
            .borderRadius(18)
            .backgroundColor(this.colors.glassBackground)
          
          Text('⚙️')
            .fontSize(18)
        }
        .width(36)
        .height(36)
        .margin({ left: 8 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/ThemeSettingsPage' });
        })
        
        // 添加记忆按钮
        Stack() {
          Column()
            .width(36)
            .height(36)
            .borderRadius(18)
            .linearGradient({
              angle: 135,
              colors: [
                [this.colors.accent, 0],
                [this.colors.primary, 1]
              ]
            })
          
          Text('+')
            .fontSize(22)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
        }
        .width(36)
        .height(36)
        .margin({ left: 8 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/CreateMemoryPage' });
        })
      }
    }
    .width('100%')
    .height(64)
    .padding({ left: 20, right: 20 })
    .linearGradient({
      angle: 90,
      colors: [
        [this.colors.navBackground, 0],
        [this.colors.navBackground + '90', 1]
      ]
    })
    .shadow({
      radius: 15,
      color: this.colors.primary + '30',
      offsetX: 0,
      offsetY: 5
    })
  }
  
  /**
   * 构建地图区域
   */
  @Builder
  buildMapArea() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 地图占位 - 使用渐变背景模拟地图
      Column() {
        // 顶部搜索栏
        Row() {
          Row() {
            Text('🔍')
              .fontSize(18)
              .fontColor(this.colors.textSecondary)
            
            Text('搜索附近的记忆...')
              .fontSize(14)
              .fontColor(this.colors.textHint)
              .margin({ left: 8 })
          }
          .layoutWeight(1)
          .height(40)
          .padding({ left: 16, right: 16 })
          .backgroundColor(this.colors.glassBackground)
          .borderRadius(20)
          .onClick(() => {
            console.info('Search memories');
          })
          
          Button() {
            Text('📍')
              .fontSize(20)
          }
          .width(40)
          .height(40)
          .backgroundColor(this.colors.accent)
          .borderRadius(20)
          .margin({ left: 12 })
          .onClick(() => {
            console.info('Locate current position');
          })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16 })
        
        // 地图视觉占位
        Column() {
          // 模拟地图网格
          Stack() {
            // 网格背景
            Column() {
              ForEach([1, 2, 3, 4], (row: number) => {
                Row() {
                  ForEach([1, 2, 3, 4], (col: number) => {
                    Column()
                      .width('25%')
                      .height(60)
                      .backgroundColor((row + col) % 2 === 0 ? 
                        this.colors.primary + '15' : 
                        this.colors.primary + '08')
                      .borderWidth(0.5)
                      .borderColor(this.colors.primary + '20')
                  })
                }
                .width('100%')
              })
            }
            .width('100%')
            .height('100%')
            
            // 中心标记 - 用户位置
            Column() {
              Text('📍')
                .fontSize(32)
                .fontColor(this.colors.accent)
              
              Text('你的位置')
                .fontSize(12)
                .fontColor(this.colors.accent)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 4 })
            }
            
            // 模拟的记忆点标记
            if (this.nearbyMemories.length > 0) {
              ForEach(this.nearbyMemories.slice(0, 3), (memory: MemoryModel, index: number) => {
                Column() {
                  Text('💭')
                    .fontSize(24)
                }
                .position({
                  x: `${20 + index * 25}%`,
                  y: `${30 + index * 15}%`
                })
              })
            }
          }
          .width('100%')
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .width('100%')
        
        // 底部位置信息
        Row() {
          Text('📍')
            .fontSize(16)
          
          Text(this.currentLocation)
            .fontSize(13)
            .fontColor(this.colors.textSecondary)
            .margin({ left: 8 })
            .layoutWeight(1)
          
          if (this.nearbyMemories.length > 0) {
            Text(`发现 ${this.nearbyMemories.length} 个记忆`)
              .fontSize(12)
              .fontColor(this.colors.accent)
              .fontWeight(FontWeight.Bold)
          }
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 16, top: 8 })
        .backgroundColor(this.colors.glassBackground)
      }
      .width('100%')
      .height('100%')
      .linearGradient({
        angle: 135,
        colors: [
          [this.colors.primary + '20', 0],
          [this.colors.accent + '10', 0.5],
          [this.colors.primary + '15', 1]
        ]
      })
    }
    .width('100%')
    .layoutWeight(1)
    .margin({ left: 16, right: 16, top: 8 })
    .borderRadius(24)
    .backgroundColor(this.colors.cardBackground)
    .shadow({
      radius: 20,
      color: this.colors.primary + '30',
      offsetX: 0,
      offsetY: 10
    })
  }
  
  /**
   * 构建记忆列表
   */
  @Builder
  buildMemoryList() {
    Column() {
      // 标题栏
      Row() {
        Text('💭')
          .fontSize(20)
        
        Text('附近的记忆')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.colors.textPrimary)
          .margin({ left: 8 })
        
        Blank()
        
        if (this.nearbyMemories.length > 0) {
          Text(`${this.nearbyMemories.length}`)
            .fontSize(14)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .backgroundColor(this.colors.accent)
            .borderRadius(12)
        }
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      if (this.nearbyMemories.length === 0) {
        // 空状态
        Column() {
          Stack() {
            Column()
              .width(120)
              .height(120)
              .borderRadius(60)
              .linearGradient({
                angle: 135,
                colors: [
                  [this.colors.primary + '30', 0],
                  [this.colors.accent + '20', 1]
                ]
              })
            
            Text('💭')
              .fontSize(48)
          }
          .width(120)
          .height(120)
          .margin({ bottom: 16 })
          
          Text('附近暂无记忆')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.colors.textPrimary)
          
          Text('在当前位置埋藏第一条记忆吧')
            .fontSize(14)
            .fontColor(this.colors.textSecondary)
            .margin({ top: 8 })
          
          Button('创建记忆')
            .fontSize(14)
            .fontColor(Color.White)
            .backgroundColor(this.colors.accent)
            .borderRadius(20)
            .height(40)
            .padding({ left: 24, right: 24 })
            .margin({ top: 16 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/CreateMemoryPage' });
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List() {
          ForEach(this.nearbyMemories, (memory: MemoryModel) => {
            ListItem() {
              this.MemoryCard(memory);
            }
          }, (memory: MemoryModel) => memory.id)
        }
        .width('100%')
        .layoutWeight(1)
        .divider({ strokeWidth: 1, color: this.colors.divider, startMargin: 60, endMargin: 16 })
      }
    }
    .width('100%')
    .height(280)
    .padding(20)
    .margin({ left: 16, right: 16, bottom: 8 })
    .borderRadius(24)
    .backgroundColor(this.colors.cardBackground)
    .shadow({
      radius: 15,
      color: this.colors.primary + '20',
      offsetX: 0,
      offsetY: 5
    })
  }
  
  /**
   * 记忆卡片
   */
  @Builder
  MemoryCard(memory: MemoryModel) {
    Row() {
      // 左侧图标
      Column() {
        Stack() {
          Column()
            .width(44)
            .height(44)
            .borderRadius(22)
            .linearGradient({
              angle: 135,
              colors: [
                [this.colors.accent + '30', 0],
                [this.colors.primary + '20', 1]
              ]
            })
          
          Text(this.getMemoryTypeIcon(memory.qualityRating.memoryType))
            .fontSize(22)
        }
      }
      .width(44)
      .height(44)
      .margin({ right: 12 })
      
      // 中间内容
      Column() {
        // 标题和类型
        Row() {
          Text(this.getMemoryTypeName(memory.qualityRating.memoryType))
            .fontSize(12)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .backgroundColor(this.getMemoryTypeColor(memory.qualityRating.memoryType))
            .borderRadius(8)
          
          Blank()
          
          Text(`⭐ ${memory.interaction.dynamicWeight.toFixed(1)}`)
            .fontSize(12)
            .fontColor(this.colors.accent)
            .fontWeight(FontWeight.Bold)
        }
        .width('100%')
        .margin({ bottom: 6 })
        
        // 描述
        Text(memory.description)
          .fontSize(14)
          .fontColor(this.colors.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(20)
        
        // 底部信息
        Row() {
          Text('📍')
            .fontSize(12)
          
          Text(`${memory.location.latitude.toFixed(4)}, ${memory.location.longitude.toFixed(4)}`)
            .fontSize(12)
            .fontColor(this.colors.textSecondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
            .margin({ left: 4 })
          
          Text(this.formatTime(memory.createdAt))
            .fontSize(12)
            .fontColor(this.colors.textHint)
            .margin({ left: 8 })
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .layoutWeight(1)
      
      // 右侧箭头
      Column() {
        Text('›')
          .fontSize(24)
          .fontColor(this.colors.textHint)
      }
      .width(24)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 8 })
    .borderRadius(16)
    .backgroundColor(this.colors.glassBackground)
    .onClick(() => {
      router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: memory.id } });
    })
  }
  
  /**
   * 获取记忆类型图标
   */
  private getMemoryTypeIcon(memoryType: string): string {
    switch (memoryType) {
      case 'epic':
        return '⭐';
      case 'common':
        return '📍';
      default:
        return '💭';
    }
  }
  
  /**
   * 获取记忆类型名称
   */
  private getMemoryTypeName(memoryType: string): string {
    switch (memoryType) {
      case 'epic':
        return '史诗';
      case 'common':
        return '普通';
      default:
        return '待定';
    }
  }
  
  /**
   * 获取记忆类型颜色
   */
  private getMemoryTypeColor(memoryType: string): string {
    switch (memoryType) {
      case 'epic':
        return '#FFB800'; // 金色
      case 'common':
        return this.colors.accent;
      default:
        return '#888888';
    }
  }
  
  /**
   * 格式化时间
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    
    const minutes = Math.floor(diff / (1000 * 60));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    
    if (minutes < 1) {
      return '刚刚';
    } else if (minutes < 60) {
      return `${minutes}分钟前`;
    } else if (hours < 24) {
      return `${hours}小时前`;
    } else if (days < 7) {
      return `${days}天前`;
    } else {
      return `${date.getMonth() + 1}月${date.getDate()}日`;
    }
  }
  
  /**
   * 构建底部导航栏
   */
  @Builder
  buildBottomNavigation() {
    Row() {
      this.NavItem('🏠', '首页', 0);
      this.NavItem('🗺️', '地图', 1);
      this.NavItem('➕', '创建', 2);
      this.NavItem('👤', '我的', 3);
    }
    .width('100%')
    .height(56)
    .backgroundColor(this.colors.navBackground)
    .shadow({
      radius: 8,
      color: this.colors.shadow,
      offsetX: 0,
      offsetY: -2
    })
  }
  
  /**
   * 导航项
   */
  @Builder
  NavItem(icon: string, label: string, index: number) {
    Column() {
      Text(icon)
        .fontSize(24)
        .fontColor(this.selectedNavIndex === index ? this.colors.accent : this.colors.textSecondary)
      
      Text(label)
        .fontSize(12)
        .fontColor(this.selectedNavIndex === index ? this.colors.accent : this.colors.textSecondary)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.selectedNavIndex = index;
      this.handleNavigation(index);
    })
  }
  
  /**
   * 处理导航跳转
   */
  private handleNavigation(index: number): void {
    switch (index) {
      case 0: // 首页 - 当前页面，不跳转
        break;
      case 1: // 地图 - 跳转到探索页面
        router.pushUrl({ url: 'pages/MapExplorePage' });
        break;
      case 2: // 创建 - 跳转到创建记忆页面
        router.pushUrl({ url: 'pages/CreateMemoryPage' });
        break;
      case 3: // 我的 - 跳转到主题设置页面（暂时作为个人中心）
        router.pushUrl({ url: 'pages/ThemeSettingsPage' });
        break;
    }
  }
  
  /**
   * 构建侧边栏
   */
  @Builder
  buildSidebar() {
    Column() {
      // Logo
      Row() {
        Text('时空回声')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.colors.textPrimary)
      }
      .width('100%')
      .height(64)
      .padding({ left: 20, right: 20 })
      
      Divider().color(this.colors.divider)
      
      // 导航项
      Column() {
        this.SidebarNavItem('🏠', '首页', 0);
        this.SidebarNavItem('🗺️', '地图', 1);
        this.SidebarNavItem('➕', '创建', 2);
        this.SidebarNavItem('👤', '我的', 3);
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 16 })
      
      Divider().color(this.colors.divider)
      
      // 底部设置
      Column() {
        this.SidebarNavItem('⚙️', '设置', -1);
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width(this.sidebarWidth)
    .height('100%')
    .backgroundColor(this.colors.navBackground)
    .padding(8)
  }
  
  /**
   * 侧边栏导航项
   */
  @Builder
  SidebarNavItem(icon: string, label: string, index: number) {
    Row() {
      Text(icon)
        .fontSize(24)
      
      Text(label)
        .fontSize(16)
        .fontColor(this.colors.textPrimary)
        .margin({ left: 12 })
    }
    .width('100%')
    .height(48)
    .padding({ left: 20, right: 20 })
    .borderRadius(12)
    .backgroundColor(this.selectedNavIndex === index ? this.colors.accent + '20' : 'transparent')
    .onClick(() => {
      if (index === -1) {
        // 设置页面
        router.pushUrl({ url: 'pages/ThemeSettingsPage' });
      } else {
        this.selectedNavIndex = index;
        this.handleNavigation(index);
      }
    })
  }
  
  /**
   * 构建详情面板
   */
  @Builder
  buildDetailPanel() {
    Column() {
      Text('记忆详情')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .width('100%')
        .margin({ bottom: 16 })
      
      if (this.nearbyMemories.length > 0) {
        // 显示选中记忆的详情
        Text('选择一个记忆查看详情')
          .fontSize(14)
          .fontColor(this.colors.textSecondary)
      } else {
        Text('暂无记忆')
          .fontSize(14)
          .fontColor(this.colors.textSecondary)
      }
    }
    .width(320)
    .height('100%')
    .margin({ right: 16, top: 16, bottom: 16 })
    .padding(16)
    .borderRadius(24)
    .backgroundColor(this.colors.glassBackground)
    .backdropBlur(20)
    .opacity(0.75)
  }
}

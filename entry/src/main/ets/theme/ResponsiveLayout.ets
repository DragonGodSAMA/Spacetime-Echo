import { BreakpointSystem, BreakpointType } from './BreakpointSystem';
import { ThemeManager } from './ThemeManager';
import { ColorScheme } from './ThemeModel';

/**
 * 响应式容器组件
 * 根据断点自动调整布局
 */
@Component
export struct ResponsiveContainer {
  @Prop width: number | string = '100%';
  @Prop height: number | string = '100%';
  @Prop padding: number = 0;
  @Prop maxWidth: number = 1440;  // 最大内容宽度
  
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  @State private screenWidth: number = BreakpointSystem.getInstance().getScreenWidth();
  
  aboutToAppear(): void {
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
      this.screenWidth = BreakpointSystem.getInstance().getScreenWidth();
    });
  }
  
  build() {
    Column() {
      // 内容通过slot传入
    }
    .width(this.width)
    .height(this.height)
    .padding(this.padding)
    .constraintSize({ maxWidth: this.maxWidth })
  }
}

/**
 * 响应式网格组件
 * 根据断点自动调整列数
 */
@Component
export struct ResponsiveGrid {
  @Prop width: number | string = '100%';
  @Prop gap: number = 16;
  @Prop padding: number = 16;
  @Prop minColumnWidth: number = 280;  // 最小列宽
  
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  @State private columns: number = 1;
  
  aboutToAppear(): void {
    this.columns = BreakpointSystem.getInstance().getColumnCount();
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
      this.columns = BreakpointSystem.getInstance().getColumnCount();
    });
  }
  
  build() {
    Grid() {
      // 内容通过slot传入
    }
    .width(this.width)
    .columnsTemplate(this.getColumnsTemplate())
    .rowsGap(this.gap)
    .columnsGap(this.gap)
    .padding(this.padding)
  }
  
  private getColumnsTemplate(): string {
    let template = '';
    for (let i = 0; i < this.columns; i++) {
      template += '1fr ';
    }
    return template.trim();
  }
}

/**
 * 响应式导航栏组件
 * 根据断点自动切换底部导航栏或侧边栏
 */
@Component
export struct ResponsiveNavigation {
  @Prop selectedIndex: number = 0;
  @Prop onSelectedChange: (index: number) => void = () => {};
  
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private sidebarWidth: number = 0;
  
  private navItems: Array<{ icon: string; label: string }> = [
    { icon: '🏠', label: '首页' },
    { icon: '🗺️', label: '地图' },
    { icon: '➕', label: '创建' },
    { icon: '👤', label: '我的' }
  ];
  
  aboutToAppear(): void {
    this.sidebarWidth = BreakpointSystem.getInstance().getSidebarWidth();
    
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
      this.sidebarWidth = BreakpointSystem.getInstance().getSidebarWidth();
    });
    
    ThemeManager.getInstance().addListener(() => {
      this.colors = ThemeManager.getInstance().getColors();
    });
  }
  
  build() {
    if (this.breakpoint === BreakpointType.XS) {
      // 手表：无导航栏
      Column() {}
    } else if (this.breakpoint === BreakpointType.SM) {
      // 手机：底部导航栏
      this.BottomNavigation();
    } else {
      // 平板/PC：左侧边栏
      this.SideNavigation();
    }
  }
  
  @Builder
  BottomNavigation() {
    Row() {
      ForEach(this.navItems, (item: { icon: string; label: string }, index: number) => {
        Column() {
          Text(item.icon)
            .fontSize(24)
            .fontColor(this.selectedIndex === index ? this.colors.accent : this.colors.textSecondary)
          
          Text(item.label)
            .fontSize(12)
            .fontColor(this.selectedIndex === index ? this.colors.accent : this.colors.textSecondary)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onSelectedChange(index);
        })
      }, (item: { icon: string; label: string }) => item.label)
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
  
  @Builder
  SideNavigation() {
    Column() {
      // Logo区域
      Row() {
        Text('时空回声')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.colors.textPrimary)
      }
      .width('100%')
      .height(64)
      .padding({ left: 20, right: 20 })
      
      Divider()
        .color(this.colors.divider)
      
      // 导航项
      Column() {
        ForEach(this.navItems, (item: { icon: string; label: string }, index: number) => {
          Row() {
            Text(item.icon)
              .fontSize(24)
            
            Text(item.label)
              .fontSize(16)
              .fontColor(this.colors.textPrimary)
              .margin({ left: 12 })
          }
          .width('100%')
          .height(48)
          .padding({ left: 20, right: 20 })
          .borderRadius(12)
          .backgroundColor(this.selectedIndex === index ? this.colors.accent + '20' : 'transparent')
          .onClick(() => {
            this.onSelectedChange(index);
          })
        }, (item: { icon: string; label: string }) => item.label)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 16, bottom: 16 })
      
      // 底部设置按钮
      Row() {
        Text('⚙️')
          .fontSize(24)
        
        Text('设置')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
          .margin({ left: 12 })
      }
      .width('100%')
      .height(48)
      .padding({ left: 20, right: 20 })
      .borderRadius(12)
      .onClick(() => {
        // 跳转到设置页面
      })
    }
    .width(this.sidebarWidth)
    .height('100%')
    .backgroundColor(this.colors.navBackground)
    .padding(8)
  }
}

/**
 * 响应式两栏布局组件
 * 左侧边栏 + 右侧内容区
 */
@Component
export struct ResponsiveTwoColumn {
  @Prop leftWidth: number = 280;
  @Prop rightWidth: number | string = 'auto';
  @Prop gap: number = 0;
  @Prop showLeft: boolean = true;
  
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  
  aboutToAppear(): void {
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
    });
  }
  
  build() {
    if (this.breakpoint === BreakpointType.XS || this.breakpoint === BreakpointType.SM) {
      // 小屏：单栏布局
      Column() {
        // 右侧内容区
      }
      .width('100%')
      .height('100%')
    } else {
      // 大屏：双栏布局
      Row() {
        // 左侧边栏
        if (this.showLeft) {
          Column() {}
            .width(this.leftWidth)
            .height('100%')
        }
        
        // 右侧内容区
        Column() {}
          .width(this.rightWidth)
          .height('100%')
          .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
    }
  }
}

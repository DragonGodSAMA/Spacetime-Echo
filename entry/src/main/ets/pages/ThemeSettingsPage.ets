import { ThemeManager } from '../theme/ThemeManager';
import { ThemeType, ThemeMode, ColorScheme } from '../theme/ThemeModel';
import { BreakpointSystem, BreakpointType } from '../theme/BreakpointSystem';
import router from '@ohos.router';

/**
 * 主题设置页面
 * 支持深色/浅色主题切换、自动切换时间设置、跟随系统
 */
@Entry
@Component
struct ThemeSettingsPage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private currentTheme: ThemeType = ThemeManager.getInstance().getConfig().currentTheme;
  @State private themeMode: ThemeMode = ThemeManager.getInstance().getConfig().themeMode;
  @State private darkModeStartTime: number = ThemeManager.getInstance().getConfig().darkModeStartTime;
  @State private lightModeStartTime: number = ThemeManager.getInstance().getConfig().lightModeStartTime;
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  
  aboutToAppear(): void {
    // 监听主题变化
    ThemeManager.getInstance().addListener(() => {
      this.colors = ThemeManager.getInstance().getColors();
      this.currentTheme = ThemeManager.getInstance().getConfig().currentTheme;
      this.themeMode = ThemeManager.getInstance().getConfig().themeMode;
      this.darkModeStartTime = ThemeManager.getInstance().getConfig().darkModeStartTime;
      this.lightModeStartTime = ThemeManager.getInstance().getConfig().lightModeStartTime;
    });
    
    // 监听断点变化
    BreakpointSystem.getInstance().addListener((newBreakpoint: BreakpointType) => {
      this.breakpoint = newBreakpoint;
    });
  }
  
  build() {
    Column() {
      // 顶部导航栏
      this.NavigationBar();
      
      // 设置内容
      Scroll() {
        Column() {
          // 主题模式选择
          this.ThemeModeSection();
          
          // 主题颜色预览
          this.ColorPreviewSection();
          
          // 自动时间设置（仅当选择自动时间模式时显示）
          if (this.themeMode === ThemeMode.AUTO_TIME) {
            this.AutoTimeSection();
          }
          
          // 字体信息
          this.FontInfoSection();
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.background)
  }
  
  @Builder
  NavigationBar() {
    Row() {
      // 返回按钮
      Button('←')
        .fontSize(24)
        .fontColor(this.colors.textPrimary)
        .backgroundColor('transparent')
        .onClick(() => {
          router.back();
        })
      
      Text('主题设置')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      
      // 占位
      Button('')
        .width(48)
        .backgroundColor('transparent')
        .visibility(Visibility.Hidden)
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor(this.colors.cardBackground)
    .border({ width: 1, color: this.colors.divider })
  }
  
  @Builder
  ThemeModeSection() {
    Column() {
      Text('主题模式')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .width('100%')
        .margin({ bottom: 16 })
      
      // 手动模式
      this.ThemeModeItem(
        '手动模式',
        '手动选择深色或浅色主题',
        ThemeMode.MANUAL
      );
      
      Divider().color(this.colors.divider).margin({ top: 12, bottom: 12 });
      
      // 按时间自动切换
      this.ThemeModeItem(
        '自动切换',
        `在 ${this.darkModeStartTime}:00 自动切换深色主题，${this.lightModeStartTime}:00 切换浅色主题`,
        ThemeMode.AUTO_TIME
      );
      
      Divider().color(this.colors.divider).margin({ top: 12, bottom: 12 });
      
      // 跟随系统
      this.ThemeModeItem(
        '跟随系统',
        '自动跟随系统主题设置',
        ThemeMode.FOLLOW_SYSTEM
      );
      
      // 手动模式下的主题选择
      if (this.themeMode === ThemeMode.MANUAL) {
        Column() {
          Divider().color(this.colors.divider).margin({ top: 16, bottom: 16 });
          
          Row() {
            Text('选择主题')
              .fontSize(16)
              .fontColor(this.colors.textPrimary)
            
            Blank()
            
            Row() {
              // 浅色主题
              this.ThemeButton('浅色', ThemeType.LIGHT);
              
              // 深色主题
              this.ThemeButton('深色', ThemeType.DARK);
            }
          }
          .width('100%')
        }
      }
    }
    .width('100%')
    .padding(20)
    .margin({ bottom: 16 })
    .borderRadius(24)
    .backgroundColor(this.colors.cardBackground)
    .border({ width: 1, color: this.colors.divider })
  }
  
  @Builder
  ThemeModeItem(title: string, description: string, mode: ThemeMode) {
    Row() {
      Column() {
        Text(title)
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
          .width('100%')
        
        Text(description)
          .fontSize(12)
          .fontColor(this.colors.textSecondary)
          .width('100%')
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      
      // 单选按钮
      Radio({ value: mode, group: 'themeMode' })
        .checked(this.themeMode === mode)
        .onChange((isChecked: boolean) => {
          if (isChecked) {
            this.onThemeModeChange(mode);
          }
        })
    }
    .width('100%')
    .onClick(() => {
      this.onThemeModeChange(mode);
    })
  }
  
  @Builder
  ThemeButton(label: string, theme: ThemeType) {
    Button(label)
      .fontSize(14)
      .fontColor(this.currentTheme === theme ? '#FFFFFF' : this.colors.textPrimary)
      .backgroundColor(this.currentTheme === theme ? this.colors.accent : this.colors.glassBackground)
      .borderRadius(20)
      .height(36)
      .padding({ left: 16, right: 16 })
      .onClick(() => {
        this.onThemeChange(theme);
      })
  }
  
  @Builder
  ColorPreviewSection() {
    Column() {
      Text('颜色预览')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .width('100%')
        .margin({ bottom: 16 })
      
      // 颜色展示
      Row() {
        // 主色调
        this.ColorItem('主色调', this.colors.primary);
        
        // 强调色
        this.ColorItem('强调色', this.colors.accent);
        
        // 背景色
        this.ColorItem('背景色', this.colors.background);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      
      Row() {
        // 成功色
        this.ColorItem('成功', this.colors.success);
        
        // 警告色
        this.ColorItem('警告', this.colors.warning);
        
        // 错误色
        this.ColorItem('错误', this.colors.error);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .margin({ top: 16 })
    }
    .width('100%')
    .padding(20)
    .margin({ bottom: 16 })
    .borderRadius(24)
    .backgroundColor(this.colors.glassBackground)
    .backdropBlur(20)
    .opacity(0.75)
  }
  
  @Builder
  ColorItem(label: string, color: string) {
    Column() {
      Row()
        .width(48)
        .height(48)
        .backgroundColor(color)
        .borderRadius(12)
        .border({ width: 2, color: this.colors.divider })
      
      Text(label)
        .fontSize(12)
        .fontColor(this.colors.textSecondary)
        .margin({ top: 8 })
    }
  }
  
  @Builder
  AutoTimeSection() {
    Column() {
      Text('自动切换时间')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .width('100%')
        .margin({ bottom: 16 })
      
      // 深色主题开始时间
      Row() {
        Text('深色主题开始时间')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
        
        Blank()
        
        Text(`${this.darkModeStartTime}:00`)
          .fontSize(16)
          .fontColor(this.colors.accent)
      }
      .width('100%')
      .margin({ bottom: 12 })
      
      Slider({
        value: this.darkModeStartTime,
        min: 0,
        max: 23,
        step: 1
      })
        .width('100%')
        .blockColor(this.colors.accent)
        .trackColor(this.colors.divider)
        .onChange((value: number) => {
          this.darkModeStartTime = Math.round(value);
          this.onAutoTimeChange();
        })
      
      // 浅色主题开始时间
      Row() {
        Text('浅色主题开始时间')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
        
        Blank()
        
        Text(`${this.lightModeStartTime}:00`)
          .fontSize(16)
          .fontColor(this.colors.accent)
      }
      .width('100%')
      .margin({ top: 16, bottom: 12 })
      
      Slider({
        value: this.lightModeStartTime,
        min: 0,
        max: 23,
        step: 1
      })
        .width('100%')
        .blockColor(this.colors.accent)
        .trackColor(this.colors.divider)
        .onChange((value: number) => {
          this.lightModeStartTime = Math.round(value);
          this.onAutoTimeChange();
        })
    }
    .width('100%')
    .padding(20)
    .margin({ bottom: 16 })
    .borderRadius(24)
    .backgroundColor(this.colors.glassBackground)
    .backdropBlur(20)
    .opacity(0.75)
  }
  
  @Builder
  FontInfoSection() {
    Column() {
      Text('字体信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .width('100%')
        .margin({ bottom: 16 })
      
      Row() {
        Text('字体家族')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
        
        Blank()
        
        Text('HarmonyOS Sans')
          .fontSize(16)
          .fontColor(this.colors.accent)
      }
      .width('100%')
      .margin({ bottom: 12 })
      
      Row() {
        Text('标题大小')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
        
        Blank()
        
        Text('24vp')
          .fontSize(16)
          .fontColor(this.colors.textSecondary)
      }
      .width('100%')
      .margin({ bottom: 12 })
      
      Row() {
        Text('正文大小')
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
        
        Blank()
        
        Text('16vp')
          .fontSize(16)
          .fontColor(this.colors.textSecondary)
      }
      .width('100%')
    }
    .width('100%')
    .padding(20)
    .borderRadius(24)
    .backgroundColor(this.colors.cardBackground)
    .border({ width: 1, color: this.colors.divider })
  }
  
  /**
   * 主题模式变化处理
   */
  private async onThemeModeChange(mode: ThemeMode): Promise<void> {
    this.themeMode = mode;
    await ThemeManager.getInstance().setThemeMode(mode);
  }
  
  /**
   * 主题变化处理
   */
  private async onThemeChange(theme: ThemeType): Promise<void> {
    this.currentTheme = theme;
    await ThemeManager.getInstance().setTheme(theme);
  }
  
  /**
   * 自动时间变化处理
   */
  private async onAutoTimeChange(): Promise<void> {
    await ThemeManager.getInstance().setAutoTime(this.darkModeStartTime, this.lightModeStartTime);
  }
}

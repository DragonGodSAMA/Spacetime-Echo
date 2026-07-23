import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';
import { MemoryModel, GPSLocation, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * 足迹数据模型
 */
interface Footprint {
  id: string;
  location: GPSLocation;
  locationName: string;
  checkInTime: number;
  memoryPreview: string;
  memoryType: MemoryType;
  photoUrl: string;
}

@Entry
@Component
struct FootprintPage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private footprints: Footprint[] = [];
  @State private isLoading: boolean = true;
  @State private selectedFilter: string = 'all'; // all, recent, epic

  aboutToAppear(): void {
    this.loadFootprints();
  }

  /**
   * 加载足迹数据
   */
  private async loadFootprints(): Promise<void> {
    this.isLoading = true;
    
    try {
      // 从数据库加载记忆数据作为足迹
      const db = MemoryDatabase.getInstance();
      const memories = await db.getAllMemories();
      
      // 转换为足迹数据
      const convertedFootprints: Footprint[] = [];
      for (let i = 0; i < memories.length; i++) {
        const memory = memories[i];
        convertedFootprints.push({
          id: memory.id || `footprint_${i}`,
          location: memory.location,
          locationName: `记忆 #${i + 1}`,
          checkInTime: memory.createdAt,
          memoryPreview: memory.description?.substring(0, 50) || '',
          memoryType: MemoryType.COMMON,
          photoUrl: memory.imagePath || ''
        });
      }
      this.footprints = convertedFootprints;
      
      // 按时间倒序排列
      this.footprints.sort((a: Footprint, b: Footprint) => {
        return b.checkInTime - a.checkInTime;
      });
    } catch (error) {
      console.error('加载足迹失败:', error);
      // 使用模拟数据
      this.footprints = this.getMockFootprints();
    }
    
    this.isLoading = false;
  }

  /**
   * 获取模拟足迹数据
   */
  private getMockFootprints(): Footprint[] {
    const mockData: Footprint[] = [
      {
        id: 'fp_1',
        location: { latitude: 30.2500, longitude: 120.1500, altitude: 0 },
        locationName: '西湖 · 断桥残雪',
        checkInTime: new Date('2025-07-17 14:30:00').getTime(),
        memoryPreview: '夕阳西下，断桥上的游人渐渐散去...',
        memoryType: MemoryType.EPIC,
        photoUrl: ''
      },
      {
        id: 'fp_2',
        location: { latitude: 30.2400, longitude: 120.1400, altitude: 0 },
        locationName: '满觉陇 · 桂花雨',
        checkInTime: new Date('2025-07-16 10:15:00').getTime(),
        memoryPreview: '金桂飘香，满觉陇的秋天...',
        memoryType: MemoryType.COMMON,
        photoUrl: ''
      },
      {
        id: 'fp_3',
        location: { latitude: 30.2600, longitude: 120.1600, altitude: 0 },
        locationName: '湖滨 · 夜曲',
        checkInTime: new Date('2025-07-15 20:45:00').getTime(),
        memoryPreview: '霓虹闪烁，湖滨的夜晚...',
        memoryType: MemoryType.COMMON,
        photoUrl: ''
      },
      {
        id: 'fp_4',
        location: { latitude: 30.2300, longitude: 120.1300, altitude: 0 },
        locationName: '灵隐寺 · 梵音',
        checkInTime: new Date('2025-07-14 08:00:00').getTime(),
        memoryPreview: '晨钟暮鼓，灵隐的禅意...',
        memoryType: MemoryType.EPIC,
        photoUrl: ''
      },
      {
        id: 'fp_5',
        location: { latitude: 30.2700, longitude: 120.1700, altitude: 0 },
        locationName: '宝石山 · 日出',
        checkInTime: new Date('2025-07-13 05:30:00').getTime(),
        memoryPreview: '日出东方，宝石山的晨光...',
        memoryType: MemoryType.EPIC,
        photoUrl: ''
      }
    ];
    return mockData;
  }

  /**
   * 格式化日期
   */
  private formatDate(timestamp: number): string {
    const now = new Date().getTime();
    const diff = now - timestamp;
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    
    if (days === 0) {
      const hours = Math.floor(diff / (1000 * 60 * 60));
      if (hours === 0) {
        const minutes = Math.floor(diff / (1000 * 60));
        return `${minutes}分钟前`;
      }
      return `${hours}小时前`;
    } else if (days === 1) {
      return '昨天';
    } else if (days < 7) {
      return `${days}天前`;
    } else {
      const d = new Date(timestamp);
      return `${d.getMonth() + 1}月${d.getDate()}日`;
    }
  }

  /**
   * 获取过滤后的足迹
   */
  private getFilteredFootprints(): Footprint[] {
    if (this.selectedFilter === 'epic') {
      return this.footprints.filter((fp: Footprint) => fp.memoryType === MemoryType.EPIC);
    } else if (this.selectedFilter === 'recent') {
      const now = new Date().getTime();
      const weekAgo = now - 7 * 24 * 60 * 60 * 1000;
      return this.footprints.filter((fp: Footprint) => fp.checkInTime >= weekAgo);
    }
    return this.footprints;
  }

  build() {
    Column() {
      // 顶部导航栏
      this.NavigationBar()
      
      // 筛选栏
      this.FilterBar()
      
      // 足迹列表
      if (this.isLoading) {
        this.LoadingState()
      } else if (this.getFilteredFootprints().length === 0) {
        this.EmptyState()
      } else {
        this.FootprintList()
      }
      
      // 底部导航栏
      BottomNavBar({ currentTab: 3 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.background)
  }

  @Builder NavigationBar() {
    Row() {
      // 返回按钮
      Button() { 
        Text('←').fontSize(24).fontColor(this.colors.textPrimary) 
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .onClick(() => { router.back(); })
      
      // 标题
      Text('我的足迹')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.colors.textPrimary)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      
      // 统计
      Text(`${this.footprints.length}`)
        .fontSize(14)
        .fontColor(this.colors.textSecondary)
        .width(40)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 16 })
    .backgroundColor(this.colors.cardBackground)
    .border({ width: 1, color: this.colors.divider })
  }

  @Builder FilterBar() {
    Row() {
      Button('全部')
        .fontSize(14)
        .fontColor(this.selectedFilter === 'all' ? Color.White : this.colors.textSecondary)
        .backgroundColor(this.selectedFilter === 'all' ? this.colors.accent : Color.Transparent)
        .borderRadius(16)
        .height(32)
        .padding({ left: 16, right: 16 })
        .onClick(() => { this.selectedFilter = 'all'; })
      
      Button('本周')
        .fontSize(14)
        .fontColor(this.selectedFilter === 'recent' ? Color.White : this.colors.textSecondary)
        .backgroundColor(this.selectedFilter === 'recent' ? this.colors.accent : Color.Transparent)
        .borderRadius(16)
        .height(32)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => { this.selectedFilter = 'recent'; })
      
      Button('珍贵')
        .fontSize(14)
        .fontColor(this.selectedFilter === 'epic' ? Color.White : this.colors.textSecondary)
        .backgroundColor(this.selectedFilter === 'epic' ? this.colors.accent : Color.Transparent)
        .borderRadius(16)
        .height(32)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => { this.selectedFilter = 'epic'; })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(this.colors.cardBackground)
  }

  @Builder LoadingState() {
    Column() {
      LoadingProgress()
        .width(48)
        .height(48)
        .color(this.colors.accent)
      
      Text('加载中...')
        .fontSize(14)
        .fontColor(this.colors.textSecondary)
        .margin({ top: 16 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder EmptyState() {
    Column() {
      Text('👣')
        .fontSize(64)
        .opacity(0.3)
      
      Text('还没有足迹')
        .fontSize(18)
        .fontColor(this.colors.textSecondary)
        .margin({ top: 16 })
      
      Text('去地图上埋藏你的第一个记忆吧')
        .fontSize(14)
        .fontColor(this.colors.textHint)
        .margin({ top: 8 })
      
      Button('去探索')
        .fontSize(16)
        .fontColor(Color.White)
        .borderRadius(24)
        .height(48)
        .padding({ left: 32, right: 32 })
        .margin({ top: 24 })
        .linearGradient({
          angle: 90,
          colors: [
            [this.colors.accent, 0.0],
            [this.colors.primary, 1.0]
          ]
        })
        .shadow({
          radius: 12,
          color: this.colors.accent + '40',
          offsetX: 0,
          offsetY: 6
        })
        .onClick(() => {
          router.pushUrl({ url: 'pages/MapExplorePage' });
        })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder FootprintList() {
    List() {
      ForEach(this.getFilteredFootprints(), (footprint: Footprint) => {
        ListItem() {
          this.FootprintCard(footprint)
        }
        .margin({ bottom: 12 })
      }, (footprint: Footprint) => footprint.id)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, top: 8 })
    .scrollBar(BarState.Off)
  }

  @Builder FootprintCard(footprint: Footprint) {
    Row() {
      // 左侧：图标或照片
      Column() {
        if (footprint.memoryType === MemoryType.EPIC) {
          Text('⭐')
            .fontSize(32)
        } else {
          Text('📍')
            .fontSize(32)
        }
      }
      .width(60)
      .height(60)
      .borderRadius(18)
      .backgroundColor(footprint.memoryType === MemoryType.EPIC ? 
        this.colors.accent + '20' : this.colors.primary + '20')
      .justifyContent(FlexAlign.Center)
      
      // 右侧：信息
      Column() {
        // 地点名称
        Text(footprint.locationName)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        
        // 时间
        Text(this.formatDate(footprint.checkInTime))
          .fontSize(12)
          .fontColor(this.colors.textSecondary)
          .margin({ top: 4 })
        
        // 记忆预览
        if (footprint.memoryPreview) {
          Text(footprint.memoryPreview)
            .fontSize(13)
            .fontColor(this.colors.textHint)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 8 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 12 })
      
      // 右侧：箭头
      Text('›')
        .fontSize(24)
        .fontColor(this.colors.textHint)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.colors.cardBackground)
    .borderRadius(18)
    .border({ width: 1, color: this.colors.divider })
    .onClick(() => {
      // 跳转到足迹详情或地图查看
      prompt.showToast({ message: `查看 ${footprint.locationName} 的记忆` });
    })
  }
}

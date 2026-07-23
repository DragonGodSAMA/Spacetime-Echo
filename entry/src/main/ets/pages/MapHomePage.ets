import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme, ThemeType } from '../theme/ThemeModel';
import { BreakpointSystem, BreakpointType } from '../theme/BreakpointSystem';
import router from '@ohos.router';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { MemoryModel, GPSLocation, MemoryType } from '../model/MemoryModel';
import prompt from '@ohos.promptAction';
import geoLocationManager from '@ohos.geoLocationManager';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import { petalMaps, MapComponent, mapCommon, map } from '@kit.MapKit';
import { DeviceAdapter } from '../utils/DeviceAdapter';
import { TimelineFilterPhone, TimelineFilterTablet, TimeRange } from '../components/TimelineFilter';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * 主页地图页面
 * 展示地图和附近的记忆点
 * 支持手表、手机、平板、PC自适应
 * 基于酒店地图UI样式优化
 */

// 记忆点数据结构（用于地图标点）
interface MemoryMarkerData {
  id: string
  name: string
  type: string
  isEpic: boolean
  rating: number
  positionX: number // 地图横向位置 百分比
  positionY: number // 地图纵向位置 百分比
  description: string
}

// 单个地图标点组件（气泡 + 圆点）
@Component
struct MemoryMarker {
  @Prop memory: MemoryMarkerData
  @Prop isSelected: boolean
  @Prop colors: ColorScheme
  onSelect: () => void = () => {}

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 底层常驻小圆点
      Circle({ width: 12, height: 12 })
        .fill(this.memory.isEpic ? 0xFFB800 : this.colors.accent)
        .zIndex(1)

      // 上层类型气泡 - 选中时弹出
      Column({ space: 2 }) {
        if (this.memory.isEpic) {
          Text('EPIC')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor(0xFFB800)
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .borderRadius(4)
        }
        Text(this.memory.type)
          .fontSize(14)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Medium)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(this.memory.isEpic ? 0xFFB800 : this.colors.accent)
          .borderRadius(8)
      }
      .alignItems(HorizontalAlign.Center)
      .margin({ bottom: 14 })
      // 弹出动画：从底部原点缩放弹出
      .scale({
        x: this.isSelected ? 1 : 0,
        y: this.isSelected ? 1 : 0
      })
      .opacity(this.isSelected ? 1 : 0)
      .zIndex(2)
    }
    .width(60)
    .height(80)
    .onClick(() => {
      this.onSelect()
    })
  }
}

@Entry
@Component
struct MapHomePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private breakpoint: BreakpointType = BreakpointSystem.getInstance().getCurrentBreakpoint();
  @State private currentLocation: string = '正在定位...';
  @State private nearbyMemories: MemoryModel[] = [];
  @State private isLoading: boolean = true;
  @State private selectedNavIndex: number = 1; // 地图页默认选中第二项
  @State private sidebarWidth: number = 0;
  
  // 新增：地图标点相关状态
  @State private selectedMemoryId: string | null = null;
  @State private isPanelExpanded: boolean = false;
  @State private selectedCategory: string = '全部';

  // 新增：定位和花瓣地图相关状态
  @State private currentGPSLocation: GPSLocation | null = null;
  @State private epicMemories: MemoryModel[] = [];
  @State private commonMemories: MemoryModel[] = [];
  @State private clusteredMemories: Map<string, MemoryModel[]> = new Map();
  @State private selectedTimeRange: TimeRange = { startTime: 0, endTime: 100, label: '全部时间' };
  @State private timelinePosition: number = 50;
  @State private showTimelineFilter: boolean = false;
  
  // 地图组件相关
  @State private mapOptions: mapCommon.MapOptions = {
    position: {
      target: { latitude: 39.9042, longitude: 116.4074 },
      zoom: 15
    }
  };
  private mapController?: map.MapComponentController;
  private mapEventManager?: map.MapEventManager;
  private mapMarkers: map.Marker[] = [];
  private isMapReady: boolean = false;

  private database: MemoryDatabase | null = null;
  
  // 分类标签
  private categories: string[] = ['全部', '史诗', '普通', '待定'];
  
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
      
      // 初始化地图选项
      this.initializeMapOptions();
      
      // 获取当前位置
      await this.getCurrentLocation();
      
      await this.loadNearbyMemories();
      this.isLoading = false;
    } catch (error) {
      console.error('[MapHomePage] Initialize failed:', error);
      this.isLoading = false;
    }
  }
  
  /**
   * 初始化地图选项
   */
  private initializeMapOptions(): void {
    // 默认位置（北京天安门）
    const defaultLat = 39.9042;
    const defaultLng = 116.4074;
    
    this.mapOptions = {
      position: {
        target: {
          latitude: this.currentGPSLocation?.latitude ?? defaultLat,
          longitude: this.currentGPSLocation?.longitude ?? defaultLng
        },
        zoom: 15
      },
      mapType: mapCommon.MapType.STANDARD,
      // 设置地图样式
      styleId: 'normal'
    };
  }
  
  /**
   * 地图回调函数
   */
  private async onMapReady(err: Error | undefined, mapController: map.MapComponentController): Promise<void> {
    if (err) {
      console.error('[MapHomePage] Map initialization failed:', err);
      return;
    }
    
    this.mapController = mapController;
    this.mapEventManager = mapController.getEventManager();
    this.isMapReady = true;
    console.info('[MapHomePage] Map initialized successfully');
    
    // 添加记忆点标记
    await this.addMemoryMarkers();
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

      // 分类记忆
      this.categorizeMemories();
    } catch (error) {
      console.error('[MapHomePage] Load memories failed:', error);
    }
  }
  
  /**
   * 转換记忆数据为地图标点数据
   */
  private getMemoryMarkerData(memories: MemoryModel[]): MemoryMarkerData[] {
    return memories.map((memory, index) => {
      const markerData: MemoryMarkerData = {
        id: memory.id,
        name: memory.description.substring(0, 20),
        type: this.getMemoryTypeName(memory.qualityRating.memoryType),
        isEpic: memory.qualityRating.memoryType === 'epic',
        rating: memory.interaction.dynamicWeight,
        positionX: 15 + (index % 4) * 22, // 横向分布
        positionY: 25 + Math.floor(index / 4) * 25, // 纵向分布
        description: memory.description
      };
      return markerData;
    });
  }
  
  /**
   * 获取当前选中的记忆信息
   */
  get selectedMemory(): MemoryModel | undefined {
    return this.nearbyMemories.find(item => item.id === this.selectedMemoryId);
  }
  
  /**
   * 处理标点点击
   */
  handleMarkerClick(id: string): void {
    if (this.selectedMemoryId === id) return

    this.selectedMemoryId = id
    this.isPanelExpanded = true
  }

  /**
   * 点击地图空白区域：收起面板 + 收回气泡
   */
  handleMapBlankClick(): void {
    this.selectedMemoryId = null
    this.isPanelExpanded = false
  }

  /**
   * 获取当前位置（GPS定位）
   */
  private async getCurrentLocation(): Promise<void> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      const permissions: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION', 'ohos.permission.LOCATION'];

      // 请求权限
      const grantStatus = await atManager.requestPermissionsFromUser(context, permissions);
      if (grantStatus.authResults[0] !== 0 || grantStatus.authResults[1] !== 0) {
        prompt.showToast({ message: '需要位置权限才能定位' });
        return;
      }

      // 获取位置
      const location = await geoLocationManager.getCurrentLocation();
      this.currentGPSLocation = {
        latitude: location.latitude,
        longitude: location.longitude,
        altitude: location.altitude
      };
      this.currentLocation = `纬度: ${location.latitude.toFixed(4)}, 经度: ${location.longitude.toFixed(4)}`;

      prompt.showToast({ message: '定位成功' });
    } catch (error) {
      console.error('[MapHomePage] Get location failed:', error);
      prompt.showToast({ message: '定位失败' });
    }
  }
  
  /**
   * 在地图上添加记忆点标记
   */
  private async addMemoryMarkers(): Promise<void> {
    if (!this.mapController || !this.mapEventManager || !this.isMapReady) {
      console.warn('[MapHomePage] Map not ready for markers');
      return;
    }
    
    try {
      // 清除旧标记
      for (const marker of this.mapMarkers) {
        await marker.remove();
      }
      this.mapMarkers = [];
      
      // 添加新标记
      for (const memory of this.nearbyMemories) {
        if (!memory.location) continue;
        
        const markerOptions: mapCommon.MarkerOptions = {
          position: {
            latitude: memory.location.latitude,
            longitude: memory.location.longitude
          },
          clickable: true,
          title: memory.description.substring(0, 20),
          // 设置锚点（底部中心）
          anchorU: 0.5,
          anchorV: 1.0
        };
        
        const marker = await this.mapController?.addMarker(markerOptions);
        if (marker) {
          this.mapMarkers.push(marker);
        }
      }
      
      // 监听标记点击事件
      this.mapEventManager?.on('markerClick', (marker: map.Marker) => {
        const index = this.mapMarkers.indexOf(marker);
        if (index >= 0 && index < this.nearbyMemories.length) {
          const memory = this.nearbyMemories[index];
          this.selectedMemoryId = memory.id;
          this.isPanelExpanded = true;
          console.info(`[MapHomePage] Marker clicked: ${memory.id}`);
        }
      });
      
      console.info(`[MapHomePage] Added ${this.mapMarkers.length} markers to map`);
    } catch (error) {
      console.error('[MapHomePage] Add markers failed:', error);
    }
  }
  
  /**
   * 移动地图到指定位置
   */
  private async moveMapToLocation(location: GPSLocation, zoom?: number): Promise<void> {
    if (!this.mapController || !this.isMapReady) {
      console.warn('[MapHomePage] Map not ready');
      return;
    }
    
    try {
      // 使用animateCamera移动相机
      const cameraPosition: mapCommon.CameraPosition = {
        target: {
          latitude: location.latitude,
          longitude: location.longitude
        },
        zoom: zoom ?? 15
      };
      
      await this.mapController?.animateCamera(cameraPosition, 500);
    } catch (error) {
      console.error('[MapHomePage] Move camera failed:', error);
    }
  }

  /**
   * 拉起花瓣地图查看当前位置
   */
  private async openInPetalMaps(): Promise<void> {
    try {
      if (!this.currentGPSLocation) {
        await this.getCurrentLocation();
        if (!this.currentGPSLocation) {
          return;
        }
      }

      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: this.currentGPSLocation.latitude,
          longitude: this.currentGPSLocation.longitude
        },
        destinationName: '当前位置',
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02
      };

      await petalMaps.openMapPoiDetail(context, params);
    } catch (error) {
      console.error('[MapHomePage] Open petal maps failed:', error);
      prompt.showToast({ message: '打开花瓣地图失败' });
    }
  }

  /**
   * 拉起花瓣地图查看指定记忆位置
   */
  private async openMemoryInPetalMaps(memory: MemoryModel): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        },
        destinationName: memory.description.substring(0, 20),
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02
      };

      await petalMaps.openMapPoiDetail(context, params);
    } catch (error) {
      console.error('[MapHomePage] Open memory in petal maps failed:', error);
      prompt.showToast({ message: '打开花瓣地图失败' });
    }
  }

  /**
   * 拉起花瓣地图进行路线规划
   */
  private async planRouteToMemory(memory: MemoryModel): Promise<void> {
    try {
      if (!this.currentGPSLocation) {
        await this.getCurrentLocation();
        if (!this.currentGPSLocation) {
          return;
        }
      }

      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.RoutePlanParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        },
        destinationName: memory.description.substring(0, 20)
      };

      await petalMaps.openMapRoutePlan(context, params);
    } catch (error) {
      console.error('[MapHomePage] Plan route failed:', error);
      prompt.showToast({ message: '路线规划失败' });
    }
  }

  /**
   * 分类记忆（史诗/普通）
   */
  private categorizeMemories(): void {
    this.epicMemories = this.nearbyMemories.filter(m => m.qualityRating.memoryType === 'epic');
    this.commonMemories = this.nearbyMemories.filter(m => m.qualityRating.memoryType !== 'epic');
    this.clusterCommonMemories();
  }

  /**
   * 聚类普通记忆
   */
  private clusterCommonMemories(): void {
    this.clusteredMemories = new Map();
    const gridSize = 0.005; // 约500米
    this.commonMemories.forEach(memory => {
      const gridKey = `${Math.floor(memory.location.latitude / gridSize)}_${Math.floor(memory.location.longitude / gridSize)}`;
      if (!this.clusteredMemories.has(gridKey)) {
        this.clusteredMemories.set(gridKey, []);
      }
      this.clusteredMemories.get(gridKey)!.push(memory);
    });
  }

  /**
   * 应用时间筛选
   */
  private applyTimeFilter(): void {
    // TODO: 根据selectedTimeRange筛选记忆
    console.log('[MapHomePage] Apply time filter:', this.selectedTimeRange);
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
      
      // 底部导航栏
      BottomNavBar({ currentTab: 1 })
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
    Stack() {
      // ========== 底层：全屏地图 + 顶部UI + 底部导航 ==========
      Column() {
        // 顶部控制栏 - 玻璃态设计
        Column() {
          Row() {
            // 返回按钮
            Button() {
              Text('←').fontSize(24).fontColor(this.colors.textPrimary)
            }
            .width(44)
            .height(44)
            .backgroundColor(this.colors.glassBackground)
            .borderRadius(22)
            .border({ width: 1, color: this.colors.divider })
            .onClick(() => { router.back(); })

            // 定位按钮
            Button() {
              Text('📍').fontSize(20)
            }
            .width(44)
            .height(44)
            .backgroundColor(this.colors.glassBackground)
            .borderRadius(22)
            .border({ width: 1, color: this.colors.divider })
            .margin({ left: 12 })
            .onClick(() => this.getCurrentLocation())

            // 花瓣地图按钮
            Button() {
              Text('🗺️ 花瓣地图').fontSize(14).fontColor(this.colors.textPrimary)
            }
            .height(44)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.colors.glassBackground)
            .borderRadius(22)
            .border({ width: 1, color: this.colors.divider })
            .margin({ left: 12 })
            .onClick(() => this.openInPetalMaps())

            Blank()

            // 埋藏记忆按钮
            Button() {
              Text('✨ 埋藏记忆').fontSize(14).fontColor(Color.White)
            }
            .height(44)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.colors.accent)
            .borderRadius(22)
            .onClick(() => {
              router.pushUrl({ url: 'pages/CreateMemoryPage' });
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12 })

          // 当前位置信息
          if (this.currentGPSLocation) {
            Row() {
              Text('📍 当前位置：')
                .fontSize(12)
                .fontColor(this.colors.textSecondary)
              Text(`${this.currentGPSLocation.latitude.toFixed(4)}, ${this.currentGPSLocation.longitude.toFixed(4)}`)
                .fontSize(12)
                .fontColor(this.colors.textPrimary)
                .layoutWeight(1)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .backgroundColor(this.colors.glassBackground)
            .margin({ top: 8 })
          }
        }
        .width('100%')
        .backgroundColor(this.colors.glassBackground)
        .backdropBlur(20)

        // 顶部搜索栏 + 分类标签
        Column() {
          // 搜索栏
          Row() {
            Row() {
              Text('🔍')
                .fontSize(16)
                .fontColor(this.colors.textSecondary)

              Text('搜索记忆...')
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
                .fontSize(18)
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
          .padding({ left: 16, right: 16, top: 12 })
          
          // 横向分类标签
          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.categories, (tag: string) => {
                Text(tag)
                  .fontSize(12)
                  .fontColor(this.selectedCategory === tag ? Color.White : this.colors.textSecondary)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .backgroundColor(this.selectedCategory === tag ? this.colors.accent : this.colors.glassBackground)
                  .borderRadius(16)
                  .onClick(() => {
                    this.selectedCategory = tag;
                  })
              })
            }
            .padding({ left: 16, right: 16 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .margin({ top: 8, bottom: 8 })
        }
        .zIndex(10)

        // 地图区域
        Stack({ alignContent: Alignment.BottomEnd }) {
          // 真实地图组件
          if (this.mapOptions) {
            MapComponent({
              mapOptions: this.mapOptions,
              mapCallback: async (err: Error | undefined, mapController: map.MapComponentController) => {
                await this.onMapReady(err, mapController);
              }
            })
              .width('100%')
              .height('100%')
          } else {
            // 加载中占位
            Column() {
              Text('🗺️')
                .fontSize(48)
                .fontColor(this.colors.textSecondary)
              Text('地图加载中...')
                .fontSize(14)
                .fontColor(this.colors.textSecondary)
                .margin({ top: 8 })
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.colors.background)
          }
          
          // 右下角定位按钮
          Column() {
            Text('➤')
              .fontSize(20)
              .fontColor(this.colors.textPrimary)
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .backgroundColor(this.colors.cardBackground)
          .borderRadius(24)
          .margin({ right: 16, bottom: 16 })
          .shadow({ radius: 8, color: this.colors.shadow })
          .onClick(async () => {
            await this.getCurrentLocation();
            if (this.currentGPSLocation) {
              await this.moveMapToLocation(this.currentGPSLocation, 17);
            }
          })
        }
        .width('100%')
        .flexGrow(1)

        // 底部导航栏
        this.buildBottomNavigation();
      }
      .width('100%')
      .height('100%')

      // ========== 上层：底部详情面板（展开/收起动画） ==========
      Column() {
        // 顶部拖动指示条
        Divider()
          .width(40)
          .height(4)
          .color(this.colors.divider)
          .borderRadius(2)
          .margin({ top: 12, bottom: 16 })

        if (this.selectedMemory) {
          Column({ space: 20 }) {
            // 记忆标题 + 类型
            Row() {
              Column({ space: 6 }) {
                Text(this.selectedMemory.description.substring(0, 30))
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.colors.textPrimary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })

                // 类型标签
                Row({ space: 2 }) {
                  Text(this.getMemoryTypeName(this.selectedMemory.qualityRating.memoryType))
                    .fontSize(12)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .backgroundColor(this.getMemoryTypeColor(this.selectedMemory.qualityRating.memoryType))
                    .borderRadius(8)
                  
                  Text(`⭐ ${this.selectedMemory.interaction.dynamicWeight.toFixed(1)}`)
                    .fontSize(12)
                    .fontColor(this.colors.accent)
                    .fontWeight(FontWeight.Bold)
                    .margin({ left: 6 })
                }
              }
              .alignItems(HorizontalAlign.Start)
              .flexGrow(1)

              // 查看详情按钮
              Button('查看')
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor(this.colors.accent)
                .borderRadius(12)
                .height(40)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: this.selectedMemory!.id } });
                })
            }
            .width('100%')

            // 记忆描述
            Text(this.selectedMemory.description)
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
              .lineHeight(22)
              .width('100%')
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            // 位置信息
            Row() {
              Text('📍')
                .fontSize(16)
              
              Text(`${this.selectedMemory.location.latitude.toFixed(4)}, ${this.selectedMemory.location.longitude.toFixed(4)}`)
                .fontSize(14)
                .fontColor(this.colors.textSecondary)
                .margin({ left: 8 })
                .layoutWeight(1)
              
              Text(this.formatTime(this.selectedMemory.createdAt))
                .fontSize(12)
                .fontColor(this.colors.textHint)
            }
            .width('100%')

            // 底部操作按钮
            Row({ space: 12 }) {
              Button('查看详情')
                .flexGrow(1)
                .height(48)
                .backgroundColor(this.colors.accent)
                .borderRadius(12)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .onClick(() => {
                  router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: this.selectedMemory!.id } });
                })

              Button('查看地图')
                .flexGrow(1)
                .height(48)
                .backgroundColor(this.colors.glassBackground)
                .borderRadius(12)
                .fontSize(14)
                .fontColor(this.colors.textPrimary)
                .border({ width: 1, color: this.colors.divider })
                .onClick(() => {
                  this.openMemoryInPetalMaps(this.selectedMemory!);
                })

              Button('导航')
                .width(80)
                .height(48)
                .backgroundColor(this.colors.glassBackground)
                .fontColor(this.colors.textSecondary)
                .borderRadius(12)
                .fontSize(14)
                .onClick(() => {
                  this.planRouteToMemory(this.selectedMemory!);
                })
            }
            .width('100%')
            .margin({ top: 4 })
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 24 })
        } else {
          // 未选中记忆时的提示
          Column() {
            Text('💭')
              .fontSize(48)
              .margin({ bottom: 16 })
            
            Text('点击地图上的标记查看记忆详情')
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .layoutWeight(1)
        }
      }
      .width('100%')
      // 面板高度动画：收起0 → 展开65%
      .height(this.isPanelExpanded ? '65%' : '0%')
      .backgroundColor(this.colors.cardBackground)
      .borderRadius({ topLeft: 24, topRight: 24 })
      .shadow({ radius: 16, color: this.colors.shadow })
      .alignItems(HorizontalAlign.Center)

      // 时间轴筛选器
      TimelineFilterPhone({
        selectedTimeRange: $selectedTimeRange,
        timelinePosition: $timelinePosition,
        onTimeRangeChange: (range: TimeRange) => {
          this.selectedTimeRange = range;
          this.applyTimeFilter();
        }
      })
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
   * 构建底部导航栏（与IndexPage一致，5项+FAB按钮）
   */
  @Builder
  buildBottomNavigation() {
    Stack() {
      Row() {
        // 首页
        Column({ space: 3 }) {
          Text('🏠')
            .fontSize(20)
            .opacity(this.selectedNavIndex === 0 ? 1.0 : 0.45)
          Text('首页')
            .fontSize(10)
            .fontColor(this.selectedNavIndex === 0 ? this.colors.accent : this.colors.textSecondary)
        }
        .layoutWeight(1)
        .onClick(() => {
          this.selectedNavIndex = 0;
          this.handleNavigation(0);
        })
        
        // 星图
        Column({ space: 3 }) {
          Text('🗺️')
            .fontSize(20)
            .opacity(this.selectedNavIndex === 1 ? 1.0 : 0.45)
          Text('星图')
            .fontSize(10)
            .fontColor(this.selectedNavIndex === 1 ? this.colors.accent : this.colors.textSecondary)
        }
        .layoutWeight(1)
        .onClick(() => {
          this.selectedNavIndex = 1;
          this.handleNavigation(1);
        })
        
        // 中央悬浮按钮占位
        Column() { }.width(64)
        
        // 足迹
        Column({ space: 3 }) {
          Text('👣')
            .fontSize(20)
            .opacity(this.selectedNavIndex === 3 ? 1.0 : 0.45)
          Text('足迹')
            .fontSize(10)
            .fontColor(this.selectedNavIndex === 3 ? this.colors.accent : this.colors.textSecondary)
        }
        .layoutWeight(1)
        .onClick(() => {
          this.selectedNavIndex = 3;
          this.handleNavigation(3);
        })
        
        // 我的
        Column({ space: 3 }) {
          Text('👤')
            .fontSize(20)
            .opacity(this.selectedNavIndex === 4 ? 1.0 : 0.45)
          Text('我的')
            .fontSize(10)
            .fontColor(this.selectedNavIndex === 4 ? this.colors.accent : this.colors.textSecondary)
        }
        .layoutWeight(1)
        .onClick(() => {
          this.selectedNavIndex = 4;
          this.handleNavigation(4);
        })
      }
      .width('100%')
      .height(68)
      .padding({ left: 10, right: 10, top: 8, bottom: 14 })
      .backgroundColor(this.colors.navBackground + 'F0')  // 94% opacity
      .border({ width: { top: 1 }, color: this.colors.divider })

      // 中央悬浮：埋藏此刻
      Column({ space: 3 }) {
        Row() {
          Text('＋').fontSize(24).fontColor(Color.White)
        }
        .width(52)
        .height(52)
        .borderRadius(26)
        .justifyContent(FlexAlign.Center)
        .linearGradient({
          angle: 135,
          colors: [
            [this.colors.accent, 0.0],
            [this.colors.primary, 1.0]
          ]
        })
        .shadow({
          radius: 18,
          color: this.colors.primary + '40'
        })

        Text('埋藏此刻')
          .fontSize(10)
          .fontColor(this.colors.accent)
      }
      .offset({ y: -14 })
      .onClick(() => {
        // 跳转到创建记忆页面
        router.pushUrl({ url: 'pages/CreateMemoryPage' });
      })
    }
    .width('100%')
  }
  
  /**
   * 处理导航跳转
   */
  private handleNavigation(index: number): void {
    switch (index) {
      case 0: // 首页 - 跳转到首页
        router.pushUrl({ url: 'pages/IndexPage' });
        break;
      case 1: // 星图 - 当前页面，不跳转
        break;
      case 3: // 足迹 - 跳转到探索页面
        router.pushUrl({ url: 'pages/MapExplorePage' });
        break;
      case 4: // 我的 - 跳转到主题设置页面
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

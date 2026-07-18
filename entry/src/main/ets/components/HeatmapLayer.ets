import { MemoryModel } from '../model/MemoryModel';

/**
 * 热力图配置
 */
export interface HeatmapConfig {
  gridSize: number;        // 网格大小（度）
  maxIntensity: number;    // 最大强度
  minRadius: number;       // 最小半径
  maxRadius: number;       // 最大半径
  opacity: number;         // 透明度
}

/**
 * 热力图数据点
 */
export interface HeatmapPoint {
  latitude: number;
  longitude: number;
  intensity: number;
  radius: number;
  color: string;
}

/**
 * 网格坐标
 */
export interface GridCoordinate {
  latitude: number;
  longitude: number;
}

/**
 * 默认热力图配置
 */
export const DEFAULT_HEATMAP_CONFIG: HeatmapConfig = {
  gridSize: 0.005,        // 约500米
  maxIntensity: 10,       // 最多10个记忆为满强度
  minRadius: 20,
  maxRadius: 60,
  opacity: 0.3
};

/**
 * 热力图层组件
 * 底层：蓝→红渐变的圆形色块，显示记忆密度
 */
@Component
export struct HeatmapLayer {
  @Prop memories: MemoryModel[] = [];
  @Prop config: HeatmapConfig = DEFAULT_HEATMAP_CONFIG;
  @Prop mapCenterLat: number = 39.9042;
  @Prop mapCenterLng: number = 116.4074;
  @Prop screenWidth: number = 360;
  @Prop screenHeight: number = 600;
  
  @State heatmapPoints: HeatmapPoint[] = [];

  aboutToAppear(): void {
    this.generateHeatmap();
  }

  aboutToUpdate(): void {
    this.generateHeatmap();
  }

  /**
   * 生成热力图数据
   */
  private generateHeatmap(): void {
    const gridMap = new Map<string, number>();
    
    // 按网格聚合记忆
    this.memories.forEach(memory => {
      const gridKey = this.getGridKey(memory.location.latitude, memory.location.longitude);
      const count = gridMap.get(gridKey) || 0;
      gridMap.set(gridKey, count + 1);
    });
    
    // 转换为热力图点
    this.heatmapPoints = [];
    gridMap.forEach((count, gridKey) => {
      const coords = this.parseGridKey(gridKey);
      const intensity = Math.min(count / this.config.maxIntensity, 1);
      const radius = this.config.minRadius + 
        (this.config.maxRadius - this.config.minRadius) * intensity;
      
      this.heatmapPoints.push({
        latitude: coords.latitude,
        longitude: coords.longitude,
        intensity,
        radius,
        color: this.getIntensityColor(intensity)
      });
    });
  }

  /**
   * 获取网格键
   */
  private getGridKey(lat: number, lng: number): string {
    const gridLat = Math.floor(lat / this.config.gridSize);
    const gridLng = Math.floor(lng / this.config.gridSize);
    return `${gridLat}_${gridLng}`;
  }

  /**
   * 解析网格键
   */
  private parseGridKey(key: string): GridCoordinate {
    const parts = key.split('_');
    const gridLat = parseInt(parts[0]);
    const gridLng = parseInt(parts[1]);
    const result: GridCoordinate = {
      latitude: (gridLat + 0.5) * this.config.gridSize,
      longitude: (gridLng + 0.5) * this.config.gridSize
    };
    return result;
  }

  /**
   * 获取强度颜色（蓝→红渐变）
   */
  private getIntensityColor(intensity: number): string {
    const r = Math.floor(255 * intensity);
    const b = Math.floor(255 * (1 - intensity));
    const g = Math.floor(128 * (1 - Math.abs(intensity - 0.5) * 2));
    return `rgb(${r}, ${g}, ${b})`;
  }

  /**
   * 经度转X坐标
   */
  private lngToX(lng: number): number {
    const scale = this.screenWidth / 0.02;
    return (lng - this.mapCenterLng + 0.01) * scale;
  }

  /**
   * 纬度转Y坐标
   */
  private latToY(lat: number): number {
    const scale = this.screenHeight / 0.02;
    return (this.mapCenterLat - lat + 0.01) * scale;
  }

  build() {
    Stack() {
      ForEach(this.heatmapPoints, (point: HeatmapPoint, index: number) => {
        Circle()
          .width(point.radius * 2)
          .height(point.radius * 2)
          .fill(point.color)
          .opacity(this.config.opacity)
          .position({
            x: this.lngToX(point.longitude) - point.radius,
            y: this.latToY(point.latitude) - point.radius
          })
      })
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }
}

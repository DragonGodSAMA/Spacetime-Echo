import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 权限类型
 */
export enum PermissionType {
  /**
   * 位置权限（用于地理围栏触发）
   */
  LOCATION = 'LOCATION',
  
  /**
   * 相机权限（用于拍摄照片和视频）
   */
  CAMERA = 'CAMERA',
  
  /**
   * 麦克风权限（用于语音录制）
   */
  MICROPHONE = 'MICROPHONE',
  
  /**
   * 存储权限（用于保存记忆内容）
   */
  STORAGE = 'STORAGE',
  
  /**
   * 震动权限（用于触觉反馈）
   */
  VIBRATOR = 'VIBRATOR'
}

/**
 * 权限信息
 */
export interface PermissionInfo {
  /**
   * 权限类型
   */
  type: PermissionType;
  
  /**
   * 权限名称（系统权限标识）
   */
  permissions: Permissions[];
  
  /**
   * 权限用途说明（显示给用户）
   */
  reason: string;
  
  /**
   * 是否已授权
   */
  isGranted: boolean;
}

/**
 * 权限请求结果
 */
export interface PermissionRequestResult {
  /**
   * 是否全部授权
   */
  allGranted: boolean;
  
  /**
   * 已授权的权限
   */
  grantedPermissions: PermissionType[];
  
  /**
   * 拒绝的权限
   */
  deniedPermissions: PermissionType[];
}

/**
 * 权限管理器
 * 负责权限的申请、检查和管理
 */
export class PermissionManager {
  private static instance: PermissionManager | null = null;
  
  private context: common.UIAbilityContext | null = null;
  private permissionInfos: Map<PermissionType, PermissionInfo> = new Map();
  
  private constructor() {
    this.initPermissionInfos();
  }
  
  /**
   * 获取单例实例
   */
  static getInstance(): PermissionManager {
    if (!PermissionManager.instance) {
      PermissionManager.instance = new PermissionManager();
    }
    return PermissionManager.instance;
  }
  
  /**
   * 初始化上下文
   * @param context UIAbility上下文
   */
  initContext(context: common.UIAbilityContext): void {
    this.context = context;
    console.info('[PermissionManager] Context initialized');
  }
  
  /**
   * 初始化权限信息
   */
  private initPermissionInfos(): void {
    this.permissionInfos.set(PermissionType.LOCATION, {
      type: PermissionType.LOCATION,
      permissions: [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ],
      reason: '用于地理围栏唤醒，当您接近埋藏的记忆点时自动提醒',
      isGranted: false
    });
    
    this.permissionInfos.set(PermissionType.CAMERA, {
      type: PermissionType.CAMERA,
      permissions: ['ohos.permission.CAMERA'],
      reason: '用于拍摄照片和视频，记录您的时空记忆',
      isGranted: false
    });
    
    this.permissionInfos.set(PermissionType.MICROPHONE, {
      type: PermissionType.MICROPHONE,
      permissions: ['ohos.permission.MICROPHONE'],
      reason: '用于录制语音记忆，让您的声音穿越时空',
      isGranted: false
    });
    
    this.permissionInfos.set(PermissionType.STORAGE, {
      type: PermissionType.STORAGE,
      permissions: [
        'ohos.permission.READ_MEDIA',
        'ohos.permission.WRITE_MEDIA'
      ],
      reason: '用于保存和读取您的记忆内容',
      isGranted: false
    });
    
    this.permissionInfos.set(PermissionType.VIBRATOR, {
      type: PermissionType.VIBRATOR,
      permissions: ['ohos.permission.VIBRATE'],
      reason: '用于触觉反馈，增强埋藏和发现记忆的仪式感',
      isGranted: false
    });
  }
  
  /**
   * 检查权限是否已授权
   * @param type 权限类型
   * @returns 是否已授权
   */
  async checkPermission(type: PermissionType): Promise<boolean> {
    if (!this.context) {
      console.error('[PermissionManager] Context not initialized');
      return false;
    }
    
    const permissionInfo = this.permissionInfos.get(type);
    if (!permissionInfo) {
      console.error(`[PermissionManager] Unknown permission type: ${type}`);
      return false;
    }
    
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const grantStatus = await atManager.checkAccessToken(
        this.context.applicationInfo.accessTokenId,
        permissionInfo.permissions[0]
      );
      
      const isGranted = grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
      permissionInfo.isGranted = isGranted;
      
      console.info(`[PermissionManager] Permission ${type}: ${isGranted ? 'GRANTED' : 'DENIED'}`);
      return isGranted;
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[PermissionManager] Failed to check permission: ${err.message}`);
      return false;
    }
  }
  
  /**
   * 请求权限
   * @param types 权限类型数组
   * @param showReason 是否显示权限说明（默认true）
   * @returns 权限请求结果
   */
  async requestPermissions(
    types: PermissionType[],
    showReason: boolean = true
  ): Promise<PermissionRequestResult> {
    if (!this.context) {
      console.error('[PermissionManager] Context not initialized');
      return {
        allGranted: false,
        grantedPermissions: [],
        deniedPermissions: types
      };
    }
    
    const grantedPermissions: PermissionType[] = [];
    const deniedPermissions: PermissionType[] = [];
    
    // 显示权限说明（如果需要）
    if (showReason) {
      this.showPermissionReasons(types);
    }
    
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      
      // 收集所有需要请求的权限
      const allPermissions: Permissions[] = [];
      for (const type of types) {
        const permissionInfo = this.permissionInfos.get(type);
        if (permissionInfo) {
          allPermissions.push(...permissionInfo.permissions);
        }
      }
      
      // 请求权限
      const grantStatus = await atManager.requestPermissionsFromUser(this.context, allPermissions);
      
      // 检查每个权限类型的授权状态
      let permissionIndex = 0;
      for (const type of types) {
        const permissionInfo = this.permissionInfos.get(type);
        if (!permissionInfo) {
          deniedPermissions.push(type);
          continue;
        }
        
        // 检查该类型的所有权限是否都已授权
        let allTypePermissionsGranted = true;
        for (let i = 0; i < permissionInfo.permissions.length; i++) {
          if (grantStatus[permissionIndex + i] !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
            allTypePermissionsGranted = false;
            break;
          }
        }
        
        if (allTypePermissionsGranted) {
          permissionInfo.isGranted = true;
          grantedPermissions.push(type);
          console.info(`[PermissionManager] Permission ${type} granted`);
        } else {
          permissionInfo.isGranted = false;
          deniedPermissions.push(type);
          console.warn(`[PermissionManager] Permission ${type} denied`);
        }
        
        permissionIndex += permissionInfo.permissions.length;
      }
      
      return {
        allGranted: deniedPermissions.length === 0,
        grantedPermissions,
        deniedPermissions
      };
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[PermissionManager] Failed to request permissions: ${err.message}`);
      return {
        allGranted: false,
        grantedPermissions: [],
        deniedPermissions: types
      };
    }
  }
  
  /**
   * 显示权限说明
   * @param types 权限类型数组
   */
  private showPermissionReasons(types: PermissionType[]): void {
    console.info('[PermissionManager] Permission reasons:');
    for (const type of types) {
      const permissionInfo = this.permissionInfos.get(type);
      if (permissionInfo) {
        console.info(`  - ${type}: ${permissionInfo.reason}`);
      }
    }
    
    // TODO: 实际应用中，这里应该弹出一个对话框显示权限说明
    // 可以使用promptAction.showDialog()或自定义Dialog组件
  }
  
  /**
   * 获取权限说明文本
   * @param type 权限类型
   * @returns 权限说明
   */
  getPermissionReason(type: PermissionType): string {
    const permissionInfo = this.permissionInfos.get(type);
    return permissionInfo ? permissionInfo.reason : '';
  }
  
  /**
   * 检查所有必需权限
   * @returns 是否全部已授权
   */
  async checkAllRequiredPermissions(): Promise<boolean> {
    const requiredPermissions = [
      PermissionType.LOCATION,
      PermissionType.CAMERA,
      PermissionType.MICROPHONE,
      PermissionType.STORAGE,
      PermissionType.VIBRATOR
    ];
    
    let allGranted = true;
    for (const type of requiredPermissions) {
      const granted = await this.checkPermission(type);
      if (!granted) {
        allGranted = false;
      }
    }
    
    return allGranted;
  }
  
  /**
   * 请求核心权限（位置、相机、麦克风）
   * @returns 权限请求结果
   */
  async requestCorePermissions(): Promise<PermissionRequestResult> {
    return await this.requestPermissions([
      PermissionType.LOCATION,
      PermissionType.CAMERA,
      PermissionType.MICROPHONE
    ]);
  }
  
  /**
   * 请求存储权限
   * @returns 是否授权
   */
  async requestStoragePermission(): Promise<boolean> {
    const result = await this.requestPermissions([PermissionType.STORAGE]);
    return result.allGranted;
  }
  
  /**
   * 获取权限状态摘要
   */
  async getPermissionStatusSummary(): Promise<Map<PermissionType, boolean>> {
    const status = new Map<PermissionType, boolean>();
    
    for (const [type] of this.permissionInfos) {
      const granted = await this.checkPermission(type);
      status.set(type, granted);
    }
    
    return status;
  }
}

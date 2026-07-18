import formProvider from '@ohos.app.form.formProvider';
import formBindingData from '@ohos.app.form.formBindingData';
import FormExtensionAbility from '@ohos.app.form.FormExtensionAbility';
import { WidgetUtils } from './utils/WidgetUtils';
import { WidgetDisplayData, WidgetState } from './model/WidgetDataModel';
import Want from '@ohos.app.ability.Want';
import { BusinessError } from '@ohos.base';

/**
 * 记忆卡片提供者
 * 负责卡片的生命周期管理和数据更新
 */
export default class MemoryWidgetProvider extends FormExtensionAbility {
  // 存储卡片ID，用于配置更新时刷新
  private formIdMap: Map<string, string> = new Map();
  
  /**
   * 卡片创建时调用
   * @param want 卡片信息
   */
  onAddForm(want: Want): formBindingData.FormBindingData {
    console.info('[MemoryWidgetProvider] onAddForm called');
    
    // 获取卡片ID和名称
    const formId = want.parameters?.['ohos.extra.param.key.form_identity'] as string;
    const formName = want.parameters?.['ohos.extra.param.key.form_name'] as string;
    console.info('[MemoryWidgetProvider] Form name:', formName, 'Form ID:', formId);
    
    // 存储卡片ID
    if (formId !== undefined) {
      this.formIdMap.set(formId, formName);
    }
    
    // 创建初始数据（加载状态）
    const formData: WidgetDisplayData = {
      state: WidgetState.LOADING,
      lastUpdateTime: Date.now()
    };
    
    // 创建卡片数据绑定
    return formBindingData.createFormBindingData(formData);
  }
  
  /**
   * 卡片更新时调用
   * @param formId 卡片ID
   */
  onUpdateForm(formId: string): void {
    console.info('[MemoryWidgetProvider] onUpdateForm called, formId:', formId);
    
    // 异步更新卡片数据
    this.updateFormData(formId);
  }
  
  /**
   * 卡片移除时调用
   * @param formId 卡片ID
   */
  onRemoveForm(formId: string): void {
    console.info('[MemoryWidgetProvider] onRemoveForm called, formId:', formId);
    
    // 移除卡片ID
    this.formIdMap.delete(formId);
  }
  
  /**
   * 卡片路由事件处理
   * @param formId 卡片ID
   * @param message 消息内容
   */
  onFormEvent(formId: string, message: string): void {
    console.info('[MemoryWidgetProvider] onFormEvent called, formId:', formId, 'message:', message);
    
    // 处理点击事件
    if (message === 'refresh') {
      // 手动刷新
      this.updateFormData(formId);
    }
  }
  
  /**
   * 更新卡片数据
   * @param formId 卡片ID
   */
  private async updateFormData(formId: string): Promise<void> {
    try {
      // 获取卡片工具类实例
      const widgetUtils = WidgetUtils.getInstance();
      
      // 获取卡片显示数据
      const displayData = await widgetUtils.getWidgetDisplayData(this.context);
      
      // 创建卡片数据绑定
      const formBindingDataObj = formBindingData.createFormBindingData(displayData);
      
      // 更新卡片
      formProvider.updateForm(formId, formBindingDataObj)
        .then(() => {
          console.info('[MemoryWidgetProvider] Form updated successfully');
        })
        .catch((error: BusinessError) => {
          console.error('[MemoryWidgetProvider] Form update failed:', error.message);
        });
    } catch (error) {
      console.error('[MemoryWidgetProvider] Update form data failed:', error);
      
      // 更新为错误状态
      const errorData: WidgetDisplayData = {
        state: WidgetState.ERROR,
        errorMessage: '更新失败',
        lastUpdateTime: Date.now()
      };
      
      const formBindingDataObj = formBindingData.createFormBindingData(errorData);
      formProvider.updateForm(formId, formBindingDataObj);
    }
  }
  
  /**
   * 获取卡片刷新间隔（毫秒）
   * 默认30分钟刷新一次
   */
  static getRefreshInterval(): number {
    return 30 * 60 * 1000; // 30分钟
  }
  
  /**
   * 检查是否需要刷新
   * @param lastUpdateTime 上次更新时间
   * @returns 是否需要刷新
   */
  static needRefresh(lastUpdateTime: number): boolean {
    const now = Date.now();
    const interval = MemoryWidgetProvider.getRefreshInterval();
    return (now - lastUpdateTime) >= interval;
  }
}

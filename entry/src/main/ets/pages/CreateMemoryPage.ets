import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import common from '@ohos.app.ability.common';
import geoLocationManager from '@ohos.geoLocationManager';
import camera from '@ohos.multimedia.camera';
import image from '@ohos.multimedia.image';
import media from '@ohos.multimedia.media';
import fs from '@ohos.file.fs';
import picker from '@ohos.file.picker';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import { MemoryModel, GPSLocation, SpatialAnchor, QualityRating, InteractionInfo, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';
import { DatabaseHelper } from '../utils/DatabaseHelper';
import { AIContentAnalyzer, LocationInfo } from '../ai/AIContentAnalyzer';
import { AIAnalysisResult, DEFAULT_AI_CONFIG } from '../ai/AIAnalysisResult';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * Toast提示参数接口
 */
interface ToastOptions {
  message: string;
}

/**
 * 设备方向信息接口
 */
interface DeviceOrientation {
  pitch: number;
  roll: number;
  yaw: number;
}

/**
 * 提交记忆页面
 * 引导用户创建高质量的深度记忆
 */
@Entry
@Component
struct CreateMemoryPage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State currentAddress: string = '正在定位...';
  @State currentLocation: GPSLocation | null = null;
  @State isLocating: boolean = false;
  @State textContent: string = '';
  @State selectedImages: string[] = [];
  @State audioPath: string = '';
  @State audioDuration: number = 0;
  @State isRecording: boolean = false;
  @State recordingTime: number = 0;
  @State isAnalyzing: boolean = false;
  @State isSaving: boolean = false;
  @State showAIDialog: boolean = false;
  @State aiResult: AIAnalysisResult | null = null;
  @State deviceOrientation: DeviceOrientation = { pitch: 0, roll: 0, yaw: 0 };
  
  private database: MemoryDatabase | null = null;
  private aiAnalyzer: AIContentAnalyzer | null = null;
  private recordingTimer: number = -1;
  private audioRecorder: media.AVRecorder | null = null;
  
  /**
   * Toast提示方法
   */
  private showToast(message: string): void {
    try {
      prompt.showToast({ message: message });
    } catch (e) {
      console.error('[CreateMemoryPage] Toast failed:', e);
    }
  }

  aboutToAppear(): void {
    this.initServices();
    this.refreshLocation();
  }

  aboutToDisappear(): void {
    if (this.recordingTimer !== -1) clearInterval(this.recordingTimer);
    if (this.database) this.database.close();
  }

  private async initServices(): Promise<void> {
    try {
      const context = getContext(this);
      this.database = MemoryDatabase.getInstance(context);
      await this.database.initialize();
      this.aiAnalyzer = new AIContentAnalyzer(this.database, DEFAULT_AI_CONFIG);
    } catch (e) {
      console.error('[CreateMemoryPage] Init failed: ' + e);
    }
  }

  /**
   * 刷新定位信息 - 真实GPS定位实现
   */
  private async refreshLocation(): Promise<void> {
    this.isLocating = true;
    this.currentAddress = '正在定位...';
    try {
      // 请求定位权限
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      const permissions: Permissions[] = [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ];
      
      // 检查并请求权限
      const grantStatus = await atManager.requestPermissionsFromUser(context, permissions);
      const isLocationGranted = grantStatus.authResults[0] === 0 || grantStatus.authResults[1] === 0;
      
      if (!isLocationGranted) {
        this.currentAddress = '定位权限未授予';
        this.isLocating = false;
        prompt.showToast({ message: '请授予位置权限以使用定位功能' });
        return;
      }
      
      // 使用HarmonyOS真实定位API - 快速定位优先
      const request: geoLocationManager.SingleLocationRequest = {
        locatingPriority: geoLocationManager.LocatingPriority.PRIORITY_LOCATING_SPEED,
        locatingTimeoutMs: 10000
      };
      
      const location = await geoLocationManager.getCurrentLocation(request);
      
      // 更新位置信息
      this.currentLocation = {
        latitude: location.latitude,
        longitude: location.longitude,
        altitude: location.altitude
      };
      
      // 逆地理编码获取地址
      await this.reverseGeocode(location.latitude, location.longitude);
      
      console.info('[CreateMemoryPage] 定位成功:', this.currentAddress);
    } catch (e) {
      console.error('[CreateMemoryPage] 定位失败:', e);
      this.currentAddress = '定位失败，请检查权限';
      this.showToast('定位失败，请授予位置权限');
    } finally {
      this.isLocating = false;
    }
  }
  
  /**
   * 逆地理编码 - 将坐标转换为地址
   */
  private async reverseGeocode(latitude: number, longitude: number): Promise<void> {
    return new Promise<void>((resolve) => {
      try {
        const request: geoLocationManager.ReverseGeoCodeRequest = {
          latitude: latitude,
          longitude: longitude,
          maxItems: 1
        };
        
        geoLocationManager.getAddressesFromLocation(request, (err, data) => {
          if (err) {
            console.error('[CreateMemoryPage] 逆地理编码失败:', err);
            this.currentAddress = `${latitude.toFixed(4)}°N, ${longitude.toFixed(4)}°E`;
          } else if (data && data.length > 0) {
            const address = data[0];
            const placeName = address.placeName ?? '';
            if (placeName) {
              this.currentAddress = placeName;
            } else {
              const areaName = address.administrativeArea ?? '';
              const localityName = address.locality ?? '';
              const subLocalityName = address.subLocality ?? '';
              this.currentAddress = `${areaName}${localityName}${subLocalityName}`;
            }
          } else {
            this.currentAddress = `${latitude.toFixed(4)}°N, ${longitude.toFixed(4)}°E`;
          }
          resolve();
        });
      } catch (error) {
        console.error('[CreateMemoryPage] 逆地理编码异常:', error);
        this.currentAddress = `${latitude.toFixed(4)}°N, ${longitude.toFixed(4)}°E`;
        resolve();
      }
    });
  }

  /**
   * 选择图片 - 真实图片选择实现
   */
  private async selectImage(source: string): Promise<void> {
    if (this.selectedImages.length >= 3) {
      this.showToast('最多只能选择3张图片');
      return;
    }
    
    try {
      // 使用HarmonyOS图片选择器
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 3 - this.selectedImages.length;
      
      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      
      if (photoSelectResult && photoSelectResult.photoUris && photoSelectResult.photoUris.length > 0) {
        // 添加选中的图片URI
        for (const uri of photoSelectResult.photoUris) {
          this.selectedImages.push(uri);
        }
        this.showToast(`已选择${photoSelectResult.photoUris.length}张图片`);
        console.info('[CreateMemoryPage] 图片选择成功:', photoSelectResult.photoUris);
      }
    } catch (error) {
      console.error('[CreateMemoryPage] 图片选择失败:', error);
      this.showToast('图片选择失败，请检查权限');
    }
  }

  private removeImage(index: number): void {
    this.selectedImages.splice(index, 1);
  }

  /**
   * 切换录音状态 - 真实录音实现
   */
  private async toggleRecording(): Promise<void> {
    if (this.isRecording) {
      // 停止录音
      try {
        if (this.audioRecorder) {
          await this.audioRecorder.stop();
          await this.audioRecorder.release();
          this.audioRecorder = null;
        }
        
        this.isRecording = false;
        this.audioDuration = this.recordingTime;
        
        if (this.recordingTimer !== -1) {
          clearInterval(this.recordingTimer);
          this.recordingTimer = -1;
        }
        
        this.showToast(`录音完成：${this.audioDuration}秒`);
        console.info('[CreateMemoryPage] 录音完成:', this.audioPath);
      } catch (error) {
        console.error('[CreateMemoryPage] 停止录音失败:', error);
        this.showToast('录音保存失败');
      }
    } else {
      // 开始录音
      try {
        // 创建录音文件路径
        const fileName = `audio_${Date.now()}.m4a`;
        const context = getContext(this) as common.UIAbilityContext;
        this.audioPath = `${context.filesDir}/${fileName}`;
        
        // 创建录音器
        this.audioRecorder = await media.createAVRecorder();
        
        // 配置录音参数
        const config: media.AVRecorderConfig = {
          audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
          profile: {
            audioBitrate: 48000,
            audioChannels: 2,
            audioCodec: media.CodecMimeType.AUDIO_AAC,
            audioSampleRate: 48000,
            fileFormat: media.ContainerFormatType.CFT_MPEG_4A
          },
          url: `fd://${fs.openSync(this.audioPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE).fd}`
        };
        
        await this.audioRecorder.prepare(config);
        await this.audioRecorder.start();
        
        this.isRecording = true;
        this.recordingTime = 0;
        
        // 启动计时器
        this.recordingTimer = setInterval(() => {
          if (!this.isRecording) {
            clearInterval(this.recordingTimer);
            this.recordingTimer = -1;
            return;
          }
          this.recordingTime++;
          // 最长录音60秒
          if (this.recordingTime >= 60) {
            this.toggleRecording(); // 自动停止
          }
        }, 1000);
        
        this.showToast('开始录音');
        console.info('[CreateMemoryPage] 开始录音');
      } catch (error) {
        console.error('[CreateMemoryPage] 启动录音失败:', error);
        this.showToast('录音启动失败，请检查权限');
        this.isRecording = false;
      }
    }
  }

  private async previewAndAnalyze(): Promise<void> {
    if (!this.textContent && this.selectedImages.length === 0 && !this.audioPath) {
      const toastOptions: ToastOptions = { message: '请至少输入文字、选择图片或录制语音' };
    prompt.showToast(toastOptions);
      return;
    }
    if (!this.currentLocation) {
      const toastOptions: ToastOptions = { message: '请先获取当前位置' };
    prompt.showToast(toastOptions);
      return;
    }
    this.isAnalyzing = true;
    try {
      if (this.aiAnalyzer && this.currentLocation) {
        const locationInfo: LocationInfo = {
          latitude: this.currentLocation.latitude,
          longitude: this.currentLocation.longitude
        };
        this.aiResult = await this.aiAnalyzer.analyzeContent(null, this.textContent, this.audioPath || null, locationInfo);
        this.showAIDialog = true;
      }
    } catch (e) {
      const toastOptions: ToastOptions = { message: '分析失败，请重试' };
      prompt.showToast(toastOptions);
    } finally {
      this.isAnalyzing = false;
    }
  }

  private async handleAIFeedback(action: string): Promise<void> {
    this.showAIDialog = false;
    if (action === 'confirm') {
      await this.saveMemory();
    }
  }

  private async saveMemory(): Promise<void> {
    if (!this.database || !this.currentLocation) {
      const toastOptions: ToastOptions = { message: '保存失败，请重试' };
      prompt.showToast(toastOptions);
      return;
    }
    this.isSaving = true;
    try {
      const memory = this.createMemoryObject();
      const success = await this.database.saveMemory(memory);
      if (success) {
        const toastOptions: ToastOptions = { message: '记忆埋藏成功！' };
    prompt.showToast(toastOptions);
        setTimeout(() => { router.back(); }, 1500);
      } else {
        const toastOptions: ToastOptions = { message: '保存失败，请重试' };
      prompt.showToast(toastOptions);
      }
    } catch (e) {
      const toastOptions: ToastOptions = { message: '保存失败，请重试' };
      prompt.showToast(toastOptions);
    } finally {
      this.isSaving = false;
    }
  }

  private createMemoryObject(): MemoryModel {
    const now = Date.now();
    const spatialAnchor: SpatialAnchor = {
      pitch: this.deviceOrientation.pitch,
      roll: this.deviceOrientation.roll,
      yaw: this.deviceOrientation.yaw,
      featurePoints: []
    };
    const qualityRating: QualityRating = {
      aiScore: this.aiResult?.aiQualityScore || 50,
      uniquenessScore: this.aiResult?.uniquenessScore || 50,
      memoryType: this.aiResult?.recommendedType || MemoryType.COMMON
    };
    const interaction: InteractionInfo = {
      likeCount: 0,
      thankCount: 0,
      dynamicWeight: 1.0,
      likeCount7Days: 0,
      thankCount7Days: 0,
      echoBoostExpiry: 0
    };
    const memory = new MemoryModel(
      DatabaseHelper.generateUUID(),
      'current_user',
      this.currentLocation!,
      now,
      this.textContent,
      this.selectedImages.join(';'),
      this.audioPath,
      spatialAnchor,
      qualityRating,
      interaction,
      '' // weatherCondition - 将在后台服务中获取
    );
    return memory;
  }

  build() {
    Column() {
      this.NavigationBar()
      Scroll() {
        Column() {
          this.LocationSection()
          this.InputSection()
          if (this.selectedImages.length > 0) this.ImagePreviewSection()
          if (this.audioPath || this.isRecording) this.AudioSection()
          this.SubmitButton()
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 32 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      
      // 底部导航栏
      BottomNavBar({ currentTab: 0 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .bindSheet($$this.showAIDialog, this.AIFeedbackSheet(), { height: 'auto', backgroundColor: Color.Transparent, dragBar: false })
  }

  @Builder NavigationBar() {
    Row() {
      Button() { 
        Text('←').fontSize(24).fontColor(this.colors.textPrimary) 
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .onClick(() => { router.back(); })
      
      Text('埋藏记忆')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.colors.textPrimary)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      
      Blank().width(40)
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 8 })
    .backgroundColor(this.colors.cardBackground)
    .border({ width: 1, color: this.colors.divider })
  }

  @Builder LocationSection() {
    Column() {
      Row() {
        Text('📍').fontSize(20).margin({ right: 8 })
        Text(this.currentAddress).fontSize(14).fontColor(this.colors.textSecondary).layoutWeight(1)
        Button() {
          if (this.isLocating) {
            LoadingProgress().width(16).height(16).color(this.colors.accent)
          } else {
            Text('🔄').fontSize(16)
          }
        }
        .width(32).height(32).backgroundColor(Color.Transparent).enabled(!this.isLocating)
        .onClick(() => { this.refreshLocation(); })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.colors.cardBackground)
      .borderRadius(18)
      .border({ width: 1, color: this.colors.divider })
      .shadow({ radius: 12, color: this.colors.shadow, offsetY: 4 })
    }
    .width('100%').margin({ top: 16 })
  }

  @Builder InputSection() {
    Column() {
      Column() {
        TextArea({ placeholder: '此刻，你感受到了什么？\n试着描述风的气味、光的温度……' })
          .width('100%')
          .height(150)
          .fontSize(16)
          .fontColor(this.colors.textPrimary)
          .placeholderColor(this.colors.textHint)
          .backgroundColor(Color.Transparent)
          .onChange((value: string) => { this.textContent = value; })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.colors.cardBackground)
      .borderRadius(18)
      .border({ width: 1, color: this.colors.divider })
      .shadow({ radius: 12, color: this.colors.shadow, offsetY: 4 })
      .margin({ top: 16 })

      Row({ space: 12 }) {
        Button() {
          Column() {
            Text('📷').fontSize(24)
            Text('拍照').fontSize(12).fontColor(this.colors.textSecondary)
          }
        }
        .layoutWeight(1)
        .height(80)
        .backgroundColor(this.colors.cardBackground)
        .borderRadius(18)
        .border({ width: 1, color: this.colors.divider })
        .onClick(() => this.selectImage('camera'))
        
        Blank().width(12)
        
        Button() {
          Column() {
            Text('🖼️').fontSize(24)
            Text('相册').fontSize(12).fontColor(this.colors.textSecondary)
          }
        }
        .layoutWeight(1)
        .height(80)
        .backgroundColor(this.colors.cardBackground)
        .borderRadius(18)
        .border({ width: 1, color: this.colors.divider })
        .onClick(() => this.selectImage('album'))
        
        Blank().width(12)
        
        Button() {
          Column() {
            if (this.isRecording) {
              Text('🎙️').fontSize(24).fontColor('#FF4444')
              Text(`${this.recordingTime}s`).fontSize(12).fontColor('#FF4444')
            } else {
              Text('🎙️').fontSize(24)
              Text('录音').fontSize(12).fontColor(this.colors.textSecondary)
            }
          }
        }
        .layoutWeight(1)
        .height(80)
        .backgroundColor(this.isRecording ? '#FFF0F0' : this.colors.cardBackground)
        .borderRadius(18)
        .border({ width: 1, color: this.colors.divider })
        .onClick(() => this.toggleRecording())
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
  }

  @Builder ImagePreviewSection() {
    Column() {
      Text('已选图片').fontSize(14).fontColor('#666666').margin({ bottom: 8 })
      Row() {
        ForEach(this.selectedImages, (imagePath: string, index: number) => {
          Stack({ alignContent: Alignment.TopEnd }) {
            Column() { Text('📷').fontSize(32) }
            .width(80).height(80).backgroundColor('#F0F0F0').borderRadius(8).justifyContent(FlexAlign.Center)
            Button() { Text('×').fontSize(16).fontColor(Color.White) }
            .width(20).height(20).backgroundColor('#FF4444').borderRadius(10).margin({ top: -6, right: -6 })
            .onClick(() => this.removeImage(index))
          }
          .width(80).height(80).margin({ right: index < this.selectedImages.length - 1 ? 8 : 0 })
        })
      }
      .width('100%')
    }
    .width('100%').padding(16).backgroundColor(Color.White).borderRadius(12).margin({ top: 16 })
  }

  @Builder AudioSection() {
    Column() {
      Row() {
        Text('🎙️').fontSize(20).margin({ right: 8 })
        Text(`录音：${this.audioDuration}秒`).fontSize(14).fontColor('#1A1A1A').layoutWeight(1)
        Button() { Text('删除').fontSize(12).fontColor('#FF4444') }
        .height(28).backgroundColor(Color.Transparent)
        .onClick(() => { this.audioPath = ''; this.audioDuration = 0; })
      }
      .width('100%')
    }
    .width('100%').padding(16).backgroundColor(Color.White).borderRadius(12).margin({ top: 16 })
  }

  @Builder SubmitButton() {
    Button() {
      if (this.isAnalyzing || this.isSaving) {
        Row() {
          LoadingProgress().width(20).height(20).color(Color.White).margin({ right: 8 })
          Text(this.isAnalyzing ? 'AI分析中...' : '保存中...').fontSize(16).fontColor(Color.White)
        }
      } else {
        Text('预览并埋藏').fontSize(16).fontColor(Color.White)
      }
    }
    .width('100%')
    .height(48)
    .borderRadius(24)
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
    .enabled(!this.isAnalyzing && !this.isSaving)
    .onClick(() => { this.previewAndAnalyze(); })
  }

  @Builder AIFeedbackSheet() {
    Column() {
      Column() {
        if (this.aiResult) {
          if (this.aiResult.recommendedType === MemoryType.EPIC) {
            Column() {
              Text('✨ 史诗记忆！').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#4A90E2').margin({ bottom: 8 })
              Text('它将获得更高展示权重。').fontSize(14).fontColor('#666666').margin({ bottom: 16 })
              ForEach(this.aiResult.suggestions, (suggestion: string) => {
                Text('• ' + suggestion).fontSize(13).fontColor('#999999').width('100%').margin({ bottom: 4 })
              })
            }
            .width('100%').padding(20)
            
            Button() { Text('确认埋藏').fontSize(16).fontColor(Color.White) }
            .width('100%').height(48).backgroundColor('#4A90E2').borderRadius(24)
            .onClick(() => this.handleAIFeedback('confirm'))
            
          } else if (this.aiResult.recommendedType === MemoryType.COMMON) {
            Column() {
              Text('💡 你的记忆很真实').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#FF9800').margin({ bottom: 8 })
              Text('如果再添加一张照片或一段语音，它会更生动哦。').fontSize(14).fontColor('#666666').margin({ bottom: 16 })
              ForEach(this.aiResult.suggestions, (suggestion: string) => {
                Text('• ' + suggestion).fontSize(13).fontColor('#999999').width('100%').margin({ bottom: 4 })
              })
            }
            .width('100%').padding(20)
            
            Row() {
              Button() { Text('补充内容').fontSize(14).fontColor('#4A90E2') }
              .layoutWeight(1).height(44).backgroundColor('#F0F7FF').borderRadius(22)
              .onClick(() => this.handleAIFeedback('add_more'))
              
              Blank().width(12)
              
              Button() { Text('仍然埋藏').fontSize(14).fontColor(Color.White) }
              .layoutWeight(1).height(44).backgroundColor('#4A90E2').borderRadius(22)
              .onClick(() => this.handleAIFeedback('confirm'))
            }
            .width('100%')
            
          } else {
            Column() {
              Text('⚠️ 你的记忆有点特别').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#FF5722').margin({ bottom: 8 })
              Text('是否确认埋藏？它不会被优先展示。').fontSize(14).fontColor('#666666').margin({ bottom: 16 })
              ForEach(this.aiResult.suggestions, (suggestion: string) => {
                Text('• ' + suggestion).fontSize(13).fontColor('#999999').width('100%').margin({ bottom: 4 })
              })
            }
            .width('100%').padding(20)
            
            Row() {
              Button() { Text('修改内容').fontSize(14).fontColor('#666666') }
              .layoutWeight(1).height(44).backgroundColor('#F0F0F0').borderRadius(22)
              .onClick(() => this.handleAIFeedback('modify'))
              
              Blank().width(12)
              
              Button() { Text('确认埋藏').fontSize(14).fontColor(Color.White) }
              .layoutWeight(1).height(44).backgroundColor('#FF5722').borderRadius(22)
              .onClick(() => this.handleAIFeedback('confirm'))
            }
            .width('100%')
          }
        }
      }
      .width('100%')
      .backgroundColor(Color.White)
      .borderRadius({ topLeft: 24, topRight: 24 })
      .padding({ left: 20, right: 20, bottom: 32 })
    }
    .width('100%')
  }
}

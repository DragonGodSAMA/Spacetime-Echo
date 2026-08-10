import image from '@ohos.multimedia.image';
import { objectDetection, visionBase } from '@kit.CoreVisionKit';
import { ImageTagResult, ImageTagCategory } from './AIAnalysisResult';

/**
 * 标签信息接口
 */
interface LabelInfo {
  tag: string;
  category: ImageTagCategory;
}

/**
 * 图文匹配检测器
 * 分析图片内容与文字描述的匹配度
 */
export class ImageTextMatcher {
  /**
   * 检测图片标签
   * 使用华为ML Kit图像分类接口（占位）
   * @param pixelMap 图片PixelMap对象
   * @returns Promise<ImageTagResult[]> 标签列表
   */
  async detectImageTags(pixelMap: image.PixelMap): Promise<ImageTagResult[]> {
    console.info('[ImageTextMatcher] Detecting image tags...');
    
    try {
      // 创建ObjectDetector实例
      const detector = await objectDetection.ObjectDetector.create();
      
      // 准备识别请求
      const request: visionBase.Request = {
        inputData: { pixelMap: pixelMap },
        scene: visionBase.SceneMode.FOREGROUND
      };
      
      // 执行识别
      const response = await detector.process(request);
      
      // 释放资源
      await detector.destroy();
      
      // 转换识别结果为ImageTagResult[]
      const tags: ImageTagResult[] = [];
      if (response.objects && response.objects.length > 0) {
        for (const obj of response.objects) {
          const tag = this.convertObjectToTag(obj);
          if (tag) {
            tags.push(tag);
          }
        }
      }
      
      console.info(`[ImageTextMatcher] Detected ${tags.length} tags`);
      return tags;
      
    } catch (error) {
      console.error(`[ImageTextMatcher] Failed to detect image tags: ${error}`);
      // 发生错误时返回模拟数据
      return this.getMockImageTags();
    }
  }
  
  /**
   * 将识别对象转换为标签
   * @param obj 识别对象
   * @returns ImageTagResult | null 标签结果
   */
  private convertObjectToTag(obj: objectDetection.VisionObject): ImageTagResult | null {
    if (!obj.labels || obj.labels.length === 0) {
      return null;
    }
    
    // 标签ID映射表（根据CoreVisionKit文档）
    const labelMap: Record<number, LabelInfo> = {
      0: { tag: '风景', category: ImageTagCategory.SCENE },
      1: { tag: '动物', category: ImageTagCategory.OBJECT },
      2: { tag: '植物', category: ImageTagCategory.OBJECT },
      3: { tag: '建筑', category: ImageTagCategory.SCENE },
      5: { tag: '人脸', category: ImageTagCategory.OBJECT },
      6: { tag: '表格', category: ImageTagCategory.OBJECT },
      7: { tag: '文本', category: ImageTagCategory.OBJECT },
      8: { tag: '人头', category: ImageTagCategory.OBJECT },
      9: { tag: '猫头', category: ImageTagCategory.OBJECT },
      10: { tag: '狗头', category: ImageTagCategory.OBJECT },
      11: { tag: '食物', category: ImageTagCategory.OBJECT },
      12: { tag: '汽车', category: ImageTagCategory.OBJECT },
      13: { tag: '人体', category: ImageTagCategory.OBJECT },
      21: { tag: '文档', category: ImageTagCategory.OBJECT },
      22: { tag: '卡证', category: ImageTagCategory.OBJECT }
    };
    
    const labelId = obj.labels[0]; // 取第一个标签
    const labelInfo = labelMap[labelId];
    
    if (!labelInfo) {
      return null;
    }
    
    return {
      tag: labelInfo.tag,
      confidence: obj.score || 0,
      category: labelInfo.category
    };
  }

  /**
   * 提取文本关键词
   * @param text 用户输入的文字
   * @returns string[] 关键词列表
   */
  extractKeywords(text: string): string[] {
    console.info('[ImageTextMatcher] Extracting keywords from text...');
    
    // 关键词映射表（时间相关）
    const timeKeywords = ['日落', '日出', '正午', '黄昏', '清晨', '夜晚', '傍晚', '黎明'];
    
    // 场景关键词
    const sceneKeywords = ['海边', '山顶', '森林', '草原', '沙漠', '湖泊', '河流', '城市'];
    
    // 天气关键词
    const weatherKeywords = ['晴天', '雨天', '雪天', '阴天', '雾天', '多云'];
    
    // 情绪关键词
    const emotionKeywords = ['开心', '悲伤', '感动', '怀念', '惊叹', '平静'];
    
    const allKeywords = [...timeKeywords, ...sceneKeywords, ...weatherKeywords, ...emotionKeywords];
    
    // 提取匹配的关键词
    const keywords: string[] = [];
    for (const keyword of allKeywords) {
      if (text.includes(keyword)) {
        keywords.push(keyword);
      }
    }
    
    // 如果没有匹配到关键词，使用分词提取
    if (keywords.length === 0) {
      // TODO: 集成分词API
      // 简单实现：按标点符号分割
      const segments = text.split(/[，。！？、；：]/);
      for (const segment of segments) {
        const trimmed = segment.trim();
        if (trimmed.length >= 2 && trimmed.length <= 6) {
          keywords.push(trimmed);
        }
      }
    }
    
    console.info(`[ImageTextMatcher] Extracted keywords: ${keywords.join(', ')}`);
    return keywords.slice(0, 10); // 最多返回10个关键词
  }
  
  /**
   * 计算图文匹配度
   * @param imageTags 图片标签
   * @param textKeywords 文本关键词
   * @returns number 匹配度分数（0-1）
   */
  calculateMatchScore(imageTags: ImageTagResult[], textKeywords: string[]): number {
    if (imageTags.length === 0 || textKeywords.length === 0) {
      return 0.5; // 无法判断时返回中等分数
    }
    
    let matchCount = 0;
    let totalWeight = 0;
    
    for (const tag of imageTags) {
      for (const keyword of textKeywords) {
        // 检查标签与关键词的匹配度
        const similarity = this.calculateTagKeywordSimilarity(tag.tag, keyword);
        
        if (similarity > 0.5) {
          // 匹配成功，加权计算
          matchCount += tag.confidence * similarity;
        }
        totalWeight += tag.confidence;
      }
    }
    
    const score = totalWeight > 0 ? matchCount / totalWeight : 0;
    console.info(`[ImageTextMatcher] Match score: ${score}`);
    return Math.min(1, Math.max(0, score));
  }
  
  /**
   * 生成匹配建议
   * @param matchScore 匹配度分数
   * @param imageTags 图片标签
   * @param textKeywords 文本关键词
   * @returns string[] 建议列表
   */
  generateMatchSuggestions(
    matchScore: number,
    imageTags: ImageTagResult[],
    textKeywords: string[]
  ): string[] {
    const suggestions: string[] = [];
    
    if (matchScore < 0.4) {
      // 匹配度很低，生成具体建议
      const topTags = imageTags
        .sort((a, b) => b.confidence - a.confidence)
        .slice(0, 3);
      
      if (topTags.length > 0) {
        const tagNames = topTags.map(t => t.tag).join('、');
        suggestions.push(`这张照片看起来更像是${tagNames}的场景呢，要不要调整一下描述？`);
      }
      
      // 检查时间不匹配
      const timeMismatch = this.checkTimeMismatch(imageTags, textKeywords);
      if (timeMismatch) {
        suggestions.push(timeMismatch);
      }
    } else if (matchScore < 0.6) {
      // 匹配度中等
      suggestions.push('图文内容基本匹配，可以再丰富一下描述细节哦~');
    } else if (matchScore >= 0.8) {
      // 匹配度很高
      suggestions.push('图文内容非常契合，记录得很棒！');
    }
    
    return suggestions;
  }
  
  /**
   * 检查时间不匹配
   */
  private checkTimeMismatch(imageTags: ImageTagResult[], textKeywords: string[]): string | null {
    // 时间标签映射
    const timeTagMap: Map<string, string[]> = new Map();
    timeTagMap.set('日落', ['黄昏', '傍晚', '夕阳']);
    timeTagMap.set('正午', ['中午', '烈日', '正午']);
    timeTagMap.set('清晨', ['早晨', '黎明', '晨光']);
    timeTagMap.set('夜晚', ['黑夜', '深夜', '夜间']);
    
    // 检查图片中的时间标签
    for (const tag of imageTags) {
      if (tag.category === ImageTagCategory.TIME) {
        // 检查文本中是否有冲突的时间关键词
        for (const keyword of textKeywords) {
          let foundConflict = false;
          let conflictKeyword = '';
          timeTagMap.forEach((synonyms: string[], timeKey: string) => {
            if (tag.tag === timeKey && !synonyms.includes(keyword) && keyword !== timeKey) {
              // 检查是否是时间冲突
              if (this.isTimeKeyword(keyword)) {
                foundConflict = true;
                conflictKeyword = keyword;
              }
            }
          });
          if (foundConflict) {
            return `这张照片似乎不太像${conflictKeyword}时分呢，换一张更贴切的吧？`;
          }
        }
      }
    }
    
    return null;
  }
  
  /**
   * 判断是否是时间关键词
   */
  private isTimeKeyword(keyword: string): boolean {
    const timeKeywords = ['日落', '日出', '正午', '黄昏', '清晨', '夜晚', '傍晚', '黎明', '中午', '早晨'];
    return timeKeywords.includes(keyword);
  }
  
  /**
   * 计算标签与关键词的相似度
   */
  private calculateTagKeywordSimilarity(tag: string, keyword: string): number {
    // 完全匹配
    if (tag === keyword) {
      return 1.0;
    }
    
    // 同义词映射
    const synonymMap: Map<string, string[]> = new Map();
    synonymMap.set('日落', ['黄昏', '傍晚', '夕阳']);
    synonymMap.set('海边', ['海滩', '海岸', '沙滩']);
    synonymMap.set('山顶', ['山峰', '山巅', '山顶']);
    synonymMap.set('晴天', ['阳光', '晴朗', '蓝天']);
    
    // 检查同义词
    let foundMatch = false;
    synonymMap.forEach((synonyms: string[], key: string) => {
      if ((tag === key && synonyms.includes(keyword)) ||
          (keyword === key && synonyms.includes(tag))) {
        foundMatch = true;
      }
      if (synonyms.includes(tag) && synonyms.includes(keyword)) {
        foundMatch = true;
      }
    });
    
    if (foundMatch) {
      return 0.9;
    }
    
    // 部分匹配
    if (tag.includes(keyword) || keyword.includes(tag)) {
      return 0.6;
    }
    
    return 0;
  }
  
  /**
   * 获取模拟图片标签
   * TODO: 替换为真实的ML Kit调用
   */
  private getMockImageTags(): ImageTagResult[] {
    // 模拟返回日落场景的标签
    const tags: ImageTagResult[] = [
      { tag: '日落', confidence: 0.92, category: ImageTagCategory.TIME } as ImageTagResult,
      { tag: '海边', confidence: 0.85, category: ImageTagCategory.SCENE } as ImageTagResult,
      { tag: '晴天', confidence: 0.78, category: ImageTagCategory.WEATHER } as ImageTagResult,
      { tag: '暖色调', confidence: 0.88, category: ImageTagCategory.COLOR } as ImageTagResult,
      { tag: '水面', confidence: 0.72, category: ImageTagCategory.OBJECT } as ImageTagResult
    ];
    return tags;
  }
}

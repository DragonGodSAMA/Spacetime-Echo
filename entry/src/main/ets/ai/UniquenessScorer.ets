import { intelligence } from '@kit.ArkData';
import { MemoryModel, MemoryType } from '../model/MemoryModel';
import { UniquenessDetail, TextSimilarityResult } from './AIAnalysisResult';

/**
 * 感官描述检测结果接口
 */
interface SensoryDescriptionResult {
  types: string[];
  score: number;
}

/**
 * 通用词检测结果接口
 */
interface GenericWordsResult {
  words: string[];
  penalty: number;
}

/**
 * 独特性评分器
 * 分析内容的独特性并评分
 */
export class UniquenessScorer {
  private textEmbeddingModel: intelligence.TextEmbedding | null = null;
  
  /**
   * 初始化文本嵌入模型
   */
  async initialize(): Promise<void> {
    try {
      const textConfig: intelligence.ModelConfig = {
        version: intelligence.ModelVersion.BASIC_MODEL,
        isNpuAvailable: false,
        cachePath: "/data"
      };
      this.textEmbeddingModel = await intelligence.getTextEmbeddingModel(textConfig);
      await this.textEmbeddingModel.loadModel();
      console.info('[UniquenessScorer] Text embedding model initialized');
    } catch (error) {
      console.error(`[UniquenessScorer] Failed to initialize text embedding model: ${error}`);
    }
  }
  
  /**
   * 释放文本嵌入模型
   */
  async release(): Promise<void> {
    if (this.textEmbeddingModel) {
      await this.textEmbeddingModel.releaseModel();
      this.textEmbeddingModel = null;
      console.info('[UniquenessScorer] Text embedding model released');
    }
  }
  
  /**
   * 计算独特性评分
   * @param text 用户输入的文字
   * @param nearbyMemories 附近的记忆列表
   * @returns UniquenessDetail 独特性详情
   */
  calculateUniquenessScore(
    text: string,
    nearbyMemories: MemoryModel[]
  ): UniquenessDetail {
    console.info('[UniquenessScorer] Calculating uniqueness score...');
    
    // 1. 检测感官描写
    const sensoryResult = this.detectSensoryDescription(text);
    
    // 2. 检测通用词
    const genericResult = this.detectGenericWords(text);
    
    // 3. 计算与附近记忆的相似度
    const similarityResult = this.calculateSimilarity(text, nearbyMemories);
    
    // 4. 综合计算独特性分数
    let totalScore = 50; // 基础分
    
    // 感官描写加分（每种+10分，最多+30分）
    totalScore += Math.min(30, sensoryResult.types.length * 10);
    
    // 通用词扣分（每个-5分，最多-20分）
    totalScore -= Math.min(20, genericResult.words.length * 5);
    
    // 相似度扣分（高相似度扣更多分）
    const maxSimilarity = similarityResult.length > 0
      ? Math.max(...similarityResult.map(r => r.similarity))
      : 0;
    totalScore -= maxSimilarity * 30;
    
    // 确保分数在0-100范围内
    totalScore = Math.min(100, Math.max(0, totalScore));
    
    console.info(`[UniquenessScorer] Total uniqueness score: ${totalScore}`);
    
    return {
      totalScore,
      sensoryScore: sensoryResult.types.length * 10,
      genericPenalty: genericResult.words.length * 5,
      similarityPenalty: maxSimilarity * 30,
      sensoryTypes: sensoryResult.types,
      genericWords: genericResult.words
    };
  }
  
  /**
   * 检测感官描写
   * @param text 用户输入的文字
   * @returns { types: string[], score: number } 感官类型和得分
   */
  private detectSensoryDescription(text: string): SensoryDescriptionResult {
    // 感官关键词映射
    const sensoryKeywords: Map<string, string[]> = new Map();
    sensoryKeywords.set('视觉', ['看到', '看见', '映入眼帘', '色彩', '光影', '轮廓', '闪烁', '明亮', '昏暗', '金黄', '蔚蓝']);
    sensoryKeywords.set('听觉', ['听到', '听见', '声音', '呼啸', '轻响', '回荡', '悠扬', '清脆', '低沉', '轰鸣']);
    sensoryKeywords.set('嗅觉', ['闻到', '嗅到', '香气', '芬芳', '清新', '泥土味', '海风味', '花香']);
    sensoryKeywords.set('触觉', ['触摸', '感受', '温暖', '凉爽', '柔软', '粗糙', '光滑', '冰凉', '炙热']);
    sensoryKeywords.set('味觉', ['尝到', '味道', '甜美', '苦涩', '咸味', '鲜味', '回味']);
    
    const detectedTypes: string[] = [];
    
    sensoryKeywords.forEach((keywords: string[], senseType: string) => {
      for (const keyword of keywords) {
        if (text.includes(keyword)) {
          detectedTypes.push(senseType);
          return; // 每种感官只计一次
        }
      }
    });
    
    const result: SensoryDescriptionResult = {
      types: detectedTypes,
      score: detectedTypes.length * 10
    };
    return result;
  }
  
  /**
   * 检测通用词
   * @param text 用户输入的文字
   * @returns { words: string[], penalty: number } 通用词和扣分
   */
  private detectGenericWords(text: string): GenericWordsResult {
    // 通用词列表
    const genericWords = [
      '哈哈', '打卡', '好美', '太美了', '漂亮', '好看',
      '不错', '还行', '一般', '可以', '好的',
      '来了', '到了', '走了', '看了',
      '第一次', '最后一次', '终于',
      '推荐', '建议', '值得'
    ];
    
    const detected: string[] = [];
    
    for (const word of genericWords) {
      if (text.includes(word)) {
        detected.push(word);
      }
    }
    
    const result: GenericWordsResult = {
      words: detected,
      penalty: detected.length * 5
    };
    return result;
  }
  
  /**
   * 计算与附近记忆的文本相似度
   * @param text 用户输入的文字
   * @param nearbyMemories 附近的记忆列表
   * @returns TextSimilarityResult[] 相似度结果列表
   */
  private calculateSimilarity(
    text: string,
    nearbyMemories: MemoryModel[]
  ): TextSimilarityResult[] {
    const results: TextSimilarityResult[] = [];
    
    for (const memory of nearbyMemories) {
      if (!memory.description) {
        continue;
      }
      
      // 计算文本相似度
      const similarity = this.calculateTextSimilarity(text, memory.description);
      
      if (similarity > 0.3) { // 只记录相似度较高的
        results.push({
          memoryId: memory.id,
          similarity,
          textSnippet: memory.description.substring(0, 50)
        });
      }
    }
    
    // 按相似度排序
    results.sort((a, b) => b.similarity - a.similarity);
    
    return results.slice(0, 5); // 返回前5个最相似的
  }
  
  /**
   * 计算两段文本的相似度
   * 使用简单的词频向量余弦相似度
   * @param text1 文本1
   * @param text2 文本2
   * @returns number 相似度（0-1）
   */
  private calculateTextSimilarity(text1: string, text2: string): number {
    // TODO: 集成华为ML Kit文本向量API
    // 实际实现：
    // const vector1 = await mlKit.getTextEmbedding(text1);
    // const vector2 = await mlKit.getTextEmbedding(text2);
    // return cosineSimilarity(vector1, vector2);
    
    // 简单实现：基于共同词汇的比例
    const words1 = this.tokenize(text1);
    const words2 = this.tokenize(text2);
    
    if (words1.length === 0 || words2.length === 0) {
      return 0;
    }
    
    // 计算交集
    const set1 = new Set(words1);
    const set2 = new Set(words2);
    
    // 计算交集
    const intersectionSet = new Set<string>();
    set1.forEach((x: string) => {
      if (set2.has(x)) {
        intersectionSet.add(x);
      }
    });
    
    // 计算并集
    const unionSet = new Set<string>();
    set1.forEach((x: string) => {
      unionSet.add(x);
    });
    set2.forEach((x: string) => {
      unionSet.add(x);
    });
    
    // Jaccard相似度
    return intersectionSet.size / unionSet.size;
  }
  
  /**
   * 文本分词
   * @param text 文本
   * @returns string[] 词汇列表
   */
  private tokenize(text: string): string[] {
    // TODO: 集成真实的分词API
    // 简单实现：按标点符号分割，并过滤短词
    const tokens = text.split(/[，。！？、；：\s]+/);
    return tokens.filter(t => t.length >= 2);
  }
  
  /**
   * 根据独特性分数确定记忆类型
   * @param uniquenessScore 独特性分数
   * @returns MemoryType 记忆类型
   */
  determineMemoryType(uniquenessScore: number): MemoryType {
    if (uniquenessScore >= 70) {
      return MemoryType.EPIC;
    } else if (uniquenessScore >= 40) {
      return MemoryType.COMMON;
    } else {
      return MemoryType.PENDING;
    }
  }
  
  /**
   * 生成独特性建议
   * @param uniquenessDetail 独特性详情
   * @returns string[] 建议列表
   */
  generateUniquenessSuggestions(uniquenessDetail: UniquenessDetail): string[] {
    const suggestions: string[] = [];
    
    // 感官描写建议
    if (uniquenessDetail.sensoryTypes.length < 2) {
      const missingSenses = this.getMissingSenses(uniquenessDetail.sensoryTypes);
      suggestions.push(`可以尝试加入一些${missingSenses}描写，让记忆更生动立体~`);
    }
    
    // 通用词建议
    if (uniquenessDetail.genericWords.length > 0) {
      suggestions.push(`"${uniquenessDetail.genericWords.join('、')}"这类表达比较常见，试试用自己的话描述吧~`);
    }
    
    // 相似度建议
    if (uniquenessDetail.similarityPenalty > 10) {
      suggestions.push('附近已经有类似的记忆了，可以尝试记录一些不同的角度或感受~');
    }
    
    // 高独特性鼓励
    if (uniquenessDetail.totalScore >= 70) {
      suggestions.push('这段描述很有个人特色，记录得很用心！');
    }
    
    return suggestions;
  }
  
  /**
   * 获取缺失的感官类型
   */
  private getMissingSenses(detectedTypes: string[]): string {
    const allSenses = ['视觉', '听觉', '嗅觉', '触觉', '味觉'];
    const missing = allSenses.filter(s => !detectedTypes.includes(s));
    
    if (missing.length === 0) {
      return '';
    }
    
    // 返回前2个缺失的感官
    return missing.slice(0, 2).join('或');
  }
}

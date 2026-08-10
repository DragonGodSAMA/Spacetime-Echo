import abilityTest from './test/Ability.test';
import listTest from './test/List.test';
import memoryDatabaseTest from './test/MemoryDatabase.test';
import aiContentAnalyzerTest from './test/AIContentAnalyzer.test';
import memoryManagementTest from './test/MemoryManagement.test';

export default function testsuite() {
  // 原有测试套件
  abilityTest();
  listTest();
  
  // 新增的核心功能测试套件
  memoryDatabaseTest();
  aiContentAnalyzerTest();
  memoryManagementTest();
}

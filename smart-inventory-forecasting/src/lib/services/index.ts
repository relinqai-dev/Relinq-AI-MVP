// Export all services
export { DataCleanupService } from './data-cleanup-service';
export { ForecastingService } from './forecasting-service';
export { ForecastingIntegrationService } from './forecasting-integration-service';
export { AIAgentService } from './ai-agent-service';

// Service instances for easy import
import { DataCleanupService } from './data-cleanup-service';
import { AIAgentService } from './ai-agent-service';

export const dataCleanupService = new DataCleanupService();

// Lazy initialization for AIAgentService to avoid build-time errors
let _aiAgentService: AIAgentService | null = null;
export const aiAgentService = {
  get instance(): AIAgentService {
    if (!_aiAgentService) {
      _aiAgentService = new AIAgentService();
    }
    return _aiAgentService;
  }
};

// For backward compatibility, export a getter function
export function getAIAgentService(): AIAgentService {
  return aiAgentService.instance;
}
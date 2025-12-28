'use client'

import React, { useState, useCallback } from 'react'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Progress } from '@/components/ui/progress'
import { Alert, AlertDescription } from '@/components/ui/alert'
import { 
  CheckCircle, 
  Store, 
  Upload, 
  Package, 
  ArrowRight, 
  ArrowLeft,
  AlertCircle,
  Truck,
  BarChart3
} from 'lucide-react'
import CSVUploadComponent from '@/components/csv-import/CSVUploadComponent'
import { CSVImportResult } from '@/types/business'

interface OnboardingWizardProps {
  onComplete: () => void
}

interface StoreInfo {
  name: string
  address: string
}

export function OnboardingWizard({ onComplete }: OnboardingWizardProps) {
  const [currentStep, setCurrentStep] = useState(0)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [storeInfo, setStoreInfo] = useState<StoreInfo>({ name: '', address: '' })
  const [dataImported, setDataImported] = useState(false)
  const [importResult, setImportResult] = useState<CSVImportResult | null>(null)

  const steps = [
    {
      id: 'welcome',
      title: 'Welcome to Smart Inventory Forecasting',
      description: 'AI-powered inventory management for your retail business',
      icon: <BarChart3 className="h-12 w-12 text-violet-600" />,
    },
    {
      id: 'store',
      title: 'Set Up Your Store',
      description: 'Tell us about your business',
      icon: <Store className="h-12 w-12 text-violet-600" />,
    },
    {
      id: 'import',
      title: 'Import Your Data',
      description: 'Upload your inventory and sales data',
      icon: <Upload className="h-12 w-12 text-violet-600" />,
    },
    {
      id: 'complete',
      title: 'You\'re All Set!',
      description: 'Start optimizing your inventory',
      icon: <CheckCircle className="h-12 w-12 text-green-600" />,
    }
  ]

  const handleStoreInfoChange = (field: keyof StoreInfo, value: string) => {
    setStoreInfo(prev => ({ ...prev, [field]: value }))
    setError(null)
  }

  const handleUploadComplete = useCallback((result: CSVImportResult) => {
    setImportResult(result)
    if (result.success && result.imported_count > 0) {
      setDataImported(true)
    }
  }, [])

  const handleNext = async () => {
    setError(null)
    
    // Validation for store step
    if (currentStep === 1) {
      if (!storeInfo.name.trim()) {
        setError('Please enter your store name')
        return
      }
      
      // Save store info
      try {
        setLoading(true)
        const response = await fetch('/api/stores', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: storeInfo.name.trim(),
            address: storeInfo.address.trim() || null
          })
        })
        
        if (!response.ok) {
          throw new Error('Failed to save store information')
        }
      } catch (err) {
        setError(err instanceof Error ? err.message : 'Failed to save store')
        setLoading(false)
        return
      } finally {
        setLoading(false)
      }
    }

    if (currentStep < steps.length - 1) {
      setCurrentStep(currentStep + 1)
    } else {
      await handleComplete()
    }
  }

  const handleBack = () => {
    if (currentStep > 0) {
      setCurrentStep(currentStep - 1)
      setError(null)
    }
  }

  const handleComplete = async () => {
    setLoading(true)
    setError(null)
    
    try {
      // Mark onboarding as completed
      const response = await fetch('/api/users/onboarding', {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ completed: true })
      })
      
      if (!response.ok) {
        throw new Error('Failed to complete onboarding')
      }
      
      onComplete()
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to complete setup')
    } finally {
      setLoading(false)
    }
  }

  const handleSkipImport = () => {
    setCurrentStep(currentStep + 1)
  }

  const currentStepData = steps[currentStep]
  const progressPercentage = ((currentStep + 1) / steps.length) * 100

  const renderStepContent = () => {
    switch (currentStep) {
      case 0: // Welcome
        return (
          <div className="text-center space-y-6 py-6">
            {currentStepData.icon}
            <div className="space-y-2">
              <h2 className="text-2xl font-bold text-gray-900">
                Welcome to Smart Inventory Forecasting
              </h2>
              <p className="text-gray-600">
                We&apos;ll help you set up your AI-powered inventory management system in just a few minutes.
              </p>
            </div>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4 pt-4">
              <div className="p-4 bg-violet-50 rounded-lg">
                <Package className="h-8 w-8 text-violet-600 mx-auto mb-2" />
                <p className="font-medium text-gray-900">Track Inventory</p>
                <p className="text-sm text-gray-600">Keep accurate stock levels</p>
              </div>
              <div className="p-4 bg-violet-50 rounded-lg">
                <BarChart3 className="h-8 w-8 text-violet-600 mx-auto mb-2" />
                <p className="font-medium text-gray-900">AI Forecasting</p>
                <p className="text-sm text-gray-600">Predict demand accurately</p>
              </div>
              <div className="p-4 bg-violet-50 rounded-lg">
                <Truck className="h-8 w-8 text-violet-600 mx-auto mb-2" />
                <p className="font-medium text-gray-900">Auto Reorder</p>
                <p className="text-sm text-gray-600">Never run out of stock</p>
              </div>
            </div>
          </div>
        )

      case 1: // Store Setup
        return (
          <div className="space-y-6 py-4">
            <div className="text-center mb-6">
              {currentStepData.icon}
            </div>
            <div className="space-y-4">
              <div className="space-y-2">
                <Label htmlFor="storeName">Store Name *</Label>
                <Input
                  id="storeName"
                  placeholder="Enter your store name"
                  value={storeInfo.name}
                  onChange={(e) => handleStoreInfoChange('name', e.target.value)}
                  className="text-lg"
                />
              </div>
              <div className="space-y-2">
                <Label htmlFor="storeAddress">Store Address (Optional)</Label>
                <Input
                  id="storeAddress"
                  placeholder="123 Main Street, City, State"
                  value={storeInfo.address}
                  onChange={(e) => handleStoreInfoChange('address', e.target.value)}
                />
              </div>
            </div>
          </div>
        )

      case 2: // Data Import
        return (
          <div className="space-y-6 py-4">
            <div className="text-center mb-4">
              {currentStepData.icon}
              <p className="text-gray-600 mt-2">
                Upload your inventory data to get started with forecasting
              </p>
            </div>
            
            {dataImported && importResult ? (
              <Alert className="bg-green-50 border-green-200">
                <CheckCircle className="h-4 w-4 text-green-600" />
                <AlertDescription className="text-green-800">
                  Successfully imported {importResult.imported_count} items!
                  {importResult.error_count > 0 && (
                    <span className="block text-sm">
                      ({importResult.error_count} rows skipped due to errors)
                    </span>
                  )}
                </AlertDescription>
              </Alert>
            ) : (
              <CSVUploadComponent 
                onUploadComplete={handleUploadComplete}
                className="w-full"
              />
            )}

            <div className="text-center pt-4">
              <Button
                variant="ghost"
                onClick={handleSkipImport}
                className="text-gray-500"
              >
                Skip for now - I&apos;ll import data later
              </Button>
            </div>
          </div>
        )

      case 3: // Complete
        return (
          <div className="text-center space-y-6 py-6">
            {currentStepData.icon}
            <div className="space-y-2">
              <h2 className="text-2xl font-bold text-gray-900">
                You&apos;re All Set!
              </h2>
              <p className="text-gray-600">
                Your account is ready. Here&apos;s what you can do next:
              </p>
            </div>
            <div className="space-y-3 text-left bg-gray-50 p-4 rounded-lg">
              <div className="flex items-center gap-3">
                <CheckCircle className="h-5 w-5 text-green-600 flex-shrink-0" />
                <span>View your dashboard with AI-powered insights</span>
              </div>
              <div className="flex items-center gap-3">
                <CheckCircle className="h-5 w-5 text-green-600 flex-shrink-0" />
                <span>Set up your vendors and suppliers</span>
              </div>
              <div className="flex items-center gap-3">
                <CheckCircle className="h-5 w-5 text-green-600 flex-shrink-0" />
                <span>Generate forecasts and purchase orders</span>
              </div>
              {!dataImported && (
                <div className="flex items-center gap-3 text-amber-700">
                  <AlertCircle className="h-5 w-5 flex-shrink-0" />
                  <span>Import your data to start forecasting</span>
                </div>
              )}
            </div>
          </div>
        )

      default:
        return null
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-violet-50 to-indigo-100 py-12 px-4 sm:px-6 lg:px-8">
      <div className="max-w-lg w-full space-y-6">
        {/* Progress Bar */}
        <div className="space-y-2">
          <div className="flex justify-between text-sm text-gray-600">
            <span>Step {currentStep + 1} of {steps.length}</span>
            <span>{currentStepData.title}</span>
          </div>
          <Progress value={progressPercentage} className="h-2" />
        </div>

        {/* Main Card */}
        <Card className="shadow-xl border-0">
          <CardHeader className="pb-2">
            <CardTitle className="text-xl">{currentStepData.title}</CardTitle>
            <CardDescription>{currentStepData.description}</CardDescription>
          </CardHeader>
          <CardContent className="space-y-6">
            {/* Error Alert */}
            {error && (
              <Alert variant="destructive">
                <AlertCircle className="h-4 w-4" />
                <AlertDescription>{error}</AlertDescription>
              </Alert>
            )}

            {/* Step Content */}
            {renderStepContent()}
            
            {/* Navigation Buttons */}
            <div className="flex justify-between pt-4 border-t">
              <Button
                variant="ghost"
                onClick={handleBack}
                disabled={currentStep === 0 || loading}
                className={currentStep === 0 ? 'invisible' : ''}
              >
                <ArrowLeft className="h-4 w-4 mr-2" />
                Back
              </Button>
              <Button 
                onClick={handleNext}
                disabled={loading}
                className="bg-violet-600 hover:bg-violet-700"
              >
                {loading ? (
                  'Processing...'
                ) : currentStep === steps.length - 1 ? (
                  'Go to Dashboard'
                ) : (
                  <>
                    Next
                    <ArrowRight className="h-4 w-4 ml-2" />
                  </>
                )}
              </Button>
            </div>
          </CardContent>
        </Card>

        {/* Step Indicators */}
        <div className="flex justify-center space-x-2">
          {steps.map((step, index) => (
            <div
              key={step.id}
              className={`h-2 w-2 rounded-full transition-colors ${
                index <= currentStep ? 'bg-violet-600' : 'bg-gray-300'
              }`}
            />
          ))}
        </div>
      </div>
    </div>
  )
}
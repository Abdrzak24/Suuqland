export type PaymentMethodCode = 'zaad' | 'edahab' | 'waafi';

export interface PaymentInitRequest {
  orderId: string;
  amountUsd: number;
  payerPhone: string;
  description: string;
}

export interface PaymentInitResponse {
  provider: PaymentMethodCode;
  status: 'initiated' | 'pending_verification';
  providerReference: string;
  instructions?: string;
}

export interface PaymentVerificationResult {
  verified: boolean;
  providerReference: string;
  verifiedAt?: string;
  rawPayload?: Record<string, unknown>;
}

export interface PaymentProviderAdapter {
  readonly code: PaymentMethodCode;
  initiatePayment(req: PaymentInitRequest): Promise<PaymentInitResponse>;
  verifyServerCallback(
    rawBody: string,
    signatureHeader: string
  ): Promise<PaymentVerificationResult>;
}

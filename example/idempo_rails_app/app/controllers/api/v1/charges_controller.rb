# frozen_string_literal: true

module Api
  module V1
    class ChargesController < ActionController::API
      # POST /api/v1/charges
      def create
        payload = charge_params

        if payload[:order_id].blank? || payload[:amount].to_i <= 0
          return render json: { error: "Validation failed", message: "order_id and amount (> 0) are required" },
                        status: :unprocessable_entity
        end

        render json: {
          charge_id: "ch_#{SecureRandom.uuid}",
          order_id: payload[:order_id],
          amount: payload[:amount].to_i,
          currency: payload[:currency].presence || "IDR",
          status: "authorized"
        }, status: :created
      end

      # PATCH /api/v1/charges/:id/capture
      def capture
        render json: {
          charge_id: params[:id],
          status: "captured",
          captured_at: Time.now.utc.iso8601
        }, status: :ok
      end

      private

      def charge_params
        params.permit(:order_id, :amount, :currency)
      end
    end
  end
end
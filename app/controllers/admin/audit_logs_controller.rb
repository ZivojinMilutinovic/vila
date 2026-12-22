module Admin
  class AuditLogsController < BaseController
    def index
      @pagy, @logs = pagy(AuditLog.includes(:admin).order(created_at: :desc), limit: 50)
    end
  end
end

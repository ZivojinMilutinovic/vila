module Admin
  class BaseController < ApplicationController
    before_action :require_login
    before_action :require_admin
    layout "admin"

    private

    # Svaki admin potez u audit log (kao u odvlasnika). Čitanje tuđeg chata OBAVEZNO sa razlogom.
    def audit!(action, target: nil, reason: nil, metadata: {})
      AuditLog.log!(admin: current_user, action: action, target: target, reason: reason, metadata: metadata)
    end
  end
end

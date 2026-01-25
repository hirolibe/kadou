class ApplicationController < ActionController::Base
  include Pagy::Method

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :authenticate_user!
  before_action :set_current_user

  rescue_from CanCan::AccessDenied do |exception|
    flash[:alert] = "この操作を行う権限がありません"
    redirect_back(fallback_location: root_path)
  end

  private

  def set_current_user
    Current.user = current_user
  end
end

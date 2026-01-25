class AllocationRecommendationsController < ApplicationController
  def create
    @allocation_request = AllocationRequest.find(params[:allocation_request_id])

    @recommendation = @allocation_request.recommendations.build(recommendation_params)
    @recommendation.recommender = current_user

    authorize! :create, @recommendation

    if @recommendation.save
      respond_to do |format|
        format.html { redirect_to @allocation_request, notice: "推薦を登録しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to @allocation_request, alert: @recommendation.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  def update
    @recommendation = AllocationRecommendation.find(params[:id])

    if @recommendation.update(recommendation_params)
      respond_to do |format|
        format.html { redirect_to @recommendation.allocation_request, notice: "推薦を更新しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to @recommendation.allocation_request, alert: @recommendation.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  private

  def recommendation_params
    params.require(:allocation_recommendation).permit(:recommended_user_id, :status)
  end
end

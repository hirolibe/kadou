class ChatMessagesController < ApplicationController
  def create
    @allocation_request = AllocationRequest.find(params[:allocation_request_id])
    authorize! :create, ChatMessage.new(allocation_request: @allocation_request)

    @chat_message = @allocation_request.chat_messages.build(chat_message_params)
    @chat_message.sender = current_user

    if @chat_message.save
      respond_to do |format|
        format.html { redirect_to @allocation_request, notice: "メッセージを送信しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to @allocation_request, alert: @chat_message.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  private

  def chat_message_params
    params.require(:chat_message).permit(:message)
  end
end

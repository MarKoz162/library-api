class ReadersController < ApplicationController
  def index
    @readers = Reader.order(:name, :card_number)
  end

  def show
    @reader = Reader.find(params[:id])
  end

  def create
    @reader = Reader.create!(reader_params)
    render :show, status: :created
  end

  private

  def reader_params
    params.expect(reader: %i[card_number name email])
  end
end

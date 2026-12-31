class ReviewsController < ApplicationController
  skip_before_action :require_login, only: %i[index show]

  def index
    @reviews = Review.includes(:user, :book).order(created_at: :desc)
  end

  def show
    @review = Review.find(params[:id])
  end

  def new
    @book = Book.find(params[:book_id])
    @review = Review.new
  end

  def create
    @review = current_user.reviews.build(review_params)
    if @review.save
      redirect_to root_path, notice: 'レビューを投稿しました'
    else
      @book = @review.book
      render :new, status: :unprocessable_content
    end
  end

  private

  def review_params
    params.require(:review).permit(:pre_review).merge(book_id: params[:book_id])
  end
end

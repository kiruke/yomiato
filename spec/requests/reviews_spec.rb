require 'rails_helper'

RSpec.describe 'Reviews', type: :request do
  describe 'GET /reviews/new' do
    let(:user) do
      User.create!(
        username: 'tester',
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )
    end

    let(:book) do
      Book.create!(
        title: 'テスト',
        author: 'test',
        isbn: '1234567890123',
        google_books_id: 'test_google_books_id',
        published_at: '2022-02-02'
      )
    end

    it '未ログインの場合、ログイン画面にリダイレクトされること' do
      get '/reviews/new'

      expect(response).to redirect_to(login_path)
    end

    it 'ログイン済みユーザーはレビュー作成画面を表示できること' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }
      get new_review_path, params: {
        book_id: book.id
      }

      expect(response).to have_http_status(:success)
    end
  end

  describe 'POST /reviews' do
    let(:user) do
      User.create!(
        username: 'tester',
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )
    end

    let(:book) do
      Book.create!(
        title: 'テスト',
        author: 'test',
        isbn: '1234567890123',
        google_books_id: 'test_google_books_id',
        published_at: '2022-02-02'
      )
    end

    it 'ログイン済みユーザーが妄想レビューを保存できること' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: 'これは妄想レビューです。'
          }
        }
      end.to change(Review, :count).by(1)

      review = Review.last
      expect(review.user).to eq(user)
      expect(review.book).to eq(book)
    end

    it '未ログインユーザーはレビューを保存できないこと' do
      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: 'これは妄想レビューです。'
          }
        }
      end.not_to change(Review, :count)

      expect(response).to redirect_to(login_path)
    end

    it 'レビュー本文が空の場合、保存できないこと' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: ''
          }
        }
      end.not_to change(Review, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it '同じユーザが同じ書籍に対して複数のレビューを投稿できないこと' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: 'これは妄想レビューです。'
          }
        }
      end.to change(Review, :count).by(1)

      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: 'これは妄想レビューです。'
          }
        }
      end.not_to change(Review, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'レビュー本文が800文字を超える場合、保存できないこと' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      expect do
        post reviews_path, params: {
          book_id: book.id,
          review: {
            pre_review: 'a' * 801
          }
        }
      end.not_to change(Review, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'GET /' do
    it '未ログインでもレビュー一覧を表示できること' do
      get root_path

      expect(response).to have_http_status(:ok)
    end

    it 'レビューの書籍タイトルと本文が表示されること' do
      user = User.create!(
        username: 'tester',
        email: 'index@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )

      book = Book.create!(
        title: 'テスト書籍',
        author: 'テスト著者',
        isbn: '1234567890123',
        google_books_id: 'test_google_books_id',
        published_at: '2022-02-02'
      )

      Review.create!(
        user: user,
        book: book,
        pre_review: '読む前のレビューです。'
      )

      get root_path

      expect(response.body).to include('テスト書籍')
      expect(response.body).to include('読む前のレビューです。')
    end
  end
end

require 'rails_helper'

RSpec.describe 'Books', type: :request do
  describe 'GET /books/search' do
    let(:user) do
      User.create!(
        username: 'tester',
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )
    end

    it 'ログイン状態で書籍検索画面にアクセスできること' do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      get books_search_path

      expect(response).to have_http_status(:success)
    end

    it '未ログイン状態では書籍検索画面にアクセスできないこと' do
      get books_search_path

      expect(response).to redirect_to(login_path)
    end
  end

  describe 'POST /books' do
    let(:user) do
      User.create!(
        username: 'tester',
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )
    end

    before do
      post login_path, params: {
        email: user.email,
        password: 'password123'
      }
    end

    it 'ISBNが空でも異なる書籍は新規登録されること' do
      book_a = Book.create!(
        title: '書籍A',
        author: '著者A',
        isbn: '',
        google_books_id: 'google_books_id_a',
        published_at: '2022-02-02'
      )

      expect do
        post books_path, params: {
          book: {
            title: '書籍B',
            author: '著者B',
            isbn: '',
            google_books_id: 'google_books_id_b',
            published_at: '2022-02-02'
          }
        }
      end.to change(Book, :count).by(1)
    end

    it 'ISBNが空でも同じ書籍は重複登録されないこと' do
      book_a = Book.create!(
        title: '書籍A',
        author: '著者A',
        isbn: '',
        google_books_id: 'test_book_a',
        published_at: '2022-02-02'
      )

      expect do
        post books_path, params: {
          book: {
            title: '書籍A',
            author: '著者A',
            isbn: '',
            google_books_id: 'test_book_a',
            published_at: '2022-02-02'
          }
        }
      end.not_to change(Book, :count)

      expect(response).to redirect_to(
        new_review_path(book_id: book_a.id)
      )
    end
  end
end

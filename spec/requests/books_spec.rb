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

    it 'Google Books IDが一致する投稿済み書籍にはレビューへのリンクが表示されること' do
      book = Book.create!(
        title: 'テスト',
        author: '著者',
        isbn: '',
        google_books_id: 'test_book',
        published_at: '2022-02-02'
      )

      review = Review.create!(
        pre_review: 'テストレビュー',
        user: user,
        book: book
      )

      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      api_response = {
        'items' => [
          {
            'id' => 'test_book',
            'volumeInfo' => {
              'title' => 'テスト',
              'authors' => ['著者'],
              'publishedDate' => '2022-02-02',
              'industryIdentifiers' => [
                { 'type' => 'ISBN_13', 'identifier' => '' }
              ]
            }
          }
        ]
      }

      # モックを設定してGoogleBooksClient.searchメソッドがapi_responseを返すようにする
      allow(GoogleBooksClient).to receive(:search).and_return(api_response)

      get books_search_path, params: {
        query: 'テスト'
      }

      expect(response).to have_http_status(:success)
      expect(Capybara.string(response.body)).to have_link(I18n.t('reviews.view',
                                                                 name: Review.human_attribute_name(:pre_review), href: review_path(review)))
    end

    it 'Google Books IDが異なってもISBNが一致する投稿済み書籍にはレビューへのリンクが表示されること' do
      book = Book.create!(
        title: 'テスト',
        author: '著者',
        isbn: '9784314011778',
        google_books_id: 'test_book_a',
        published_at: '2022-02-02'
      )

      review = Review.create!(
        pre_review: 'テストレビュー',
        user: user,
        book: book
      )

      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      api_response = {
        'items' => [
          {
            'id' => 'test_book_b',
            'volumeInfo' => {
              'title' => 'テスト',
              'authors' => ['著者'],
              'publishedDate' => '2022-02-02',
              'industryIdentifiers' => [
                { 'type' => 'ISBN_13', 'identifier' => '9784314011778' }
              ]
            }
          }
        ]
      }

      # モックを設定してGoogleBooksClient.searchメソッドがapi_responseを返すようにする
      allow(GoogleBooksClient).to receive(:search).and_return(api_response)

      get books_search_path, params: {
        query: 'テスト'
      }

      expect(response).to have_http_status(:success)
      expect(Capybara.string(response.body)).to have_link(
        I18n.t('reviews.view', name: Review.human_attribute_name(:pre_review)), href: review_path(review)
      )
    end

    it 'Google Books IDとISBNが一致しない書籍にはレビュー投稿ボタンが表示されること' do
      book = Book.create!(
        title: 'テスト',
        author: '著者',
        isbn: '9784314011778',
        google_books_id: 'test_book_a',
        published_at: '2022-02-02'
      )

      review = Review.create!(
        pre_review: 'テストレビュー',
        user: user,
        book: book
      )

      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      api_response = {
        'items' => [
          {
            'id' => 'test_book',
            'volumeInfo' => {
              'title' => 'テスト',
              'authors' => ['著者'],
              'publishedDate' => '2022-02-02',
              'industryIdentifiers' => [
                { 'type' => 'ISBN_13', 'identifier' => '1184314011777' }
              ]
            }
          }
        ]
      }

      allow(GoogleBooksClient).to receive(:search).and_return(api_response)

      get books_search_path, params: {
        query: 'テスト'
      }

      expect(response).to have_http_status(:success)
      expect(Capybara.string(response.body)).to have_button(
        I18n.t('reviews.write', name: Review.human_attribute_name(:pre_review))
      )
    end

    it 'ISBNが空でもGoogle Books IDが異なる書籍にはレビュー投稿ボタンが表示されること' do
      book = Book.create!(
        title: 'テスト',
        author: '著者',
        isbn: '',
        google_books_id: 'test_book_a',
        published_at: '2022-02-02'
      )

      post login_path, params: {
        email: user.email,
        password: 'password123'
      }

      api_response = {
        'items' => [
          {
            'id' => 'test_book_b',
            'volumeInfo' => {
              'title' => 'テスト',
              'authors' => ['著者'],
              'publishedDate' => '2022-02-02',
              'industryIdentifiers' => [
                { 'type' => 'ISBN_13', 'identifier' => '' }
              ]
            }
          }
        ]
      }

      allow(GoogleBooksClient).to receive(:search).and_return(api_response)

      get books_search_path, params: {
        query: 'テスト'
      }

      expect(response).to have_http_status(:success)
      expect(Capybara.string(response.body)).to have_button(
        I18n.t('reviews.write', name: Review.human_attribute_name(:pre_review))
      )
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

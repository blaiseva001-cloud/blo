'use client';

import { useState, useEffect } from 'react';
import { getUser, isAuthenticated } from '@/lib/auth';
import { blogAPI } from '@/lib/api';
import Comment from './Comment';
import { Send } from 'lucide-react';

export default function CommentSection({ blogId, initialComments = [] }) {
  const [comments, setComments] = useState(initialComments);
  const [newComment, setNewComment] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const user = getUser();
  const authenticated = isAuthenticated();

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!newComment.trim()) return;

    setLoading(true);
    setError('');
    try {
      const token = localStorage.getItem('blog_token');
      const addedComment = await blogAPI.addComment(token, blogId, newComment);
      // Since the API returns just the added comment, we need to add user info
      const commentWithUser = {
        ...addedComment,
        user: { _id: user._id, username: user.username, email: user.email },
      };
      setComments([...comments, commentWithUser]);
      setNewComment('');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const handleUpdate = (commentId, updatedText) => {
    setComments(comments.map(c => c._id === commentId ? { ...c, text: updatedText } : c));
  };

  const handleDelete = (commentId) => {
    setComments(comments.filter(c => c._id !== commentId));
  };

  return (
    <div>
      <h3 className="text-lg font-semibold text-gray-900 mb-4">Comments ({comments.length})</h3>
      
      {authenticated ? (
        <form onSubmit={handleSubmit} className="mb-8">
          <div className="flex items-start space-x-3">
            <div className="flex-1">
              <textarea
                value={newComment}
                onChange={(e) => setNewComment(e.target.value)}
                placeholder="Write a comment..."
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-gray-500 focus:border-transparent resize-none"
                rows="3"
                required
              />
              {error && <p className="mt-2 text-sm text-red-600">{error}</p>}
            </div>
            <button
              type="submit"
              disabled={loading}
              className="px-4 py-2 bg-gray-900 text-white rounded-lg hover:bg-gray-800 disabled:opacity-50 disabled:cursor-not-allowed flex items-center"
            >
              <Send size={18} className="mr-2" />
              {loading ? 'Sending...' : 'Post'}
            </button>
          </div>
        </form>
      ) : (
        <div className="mb-8 p-4 bg-gray-100 rounded-lg text-center">
          <p className="text-gray-600">
            Please <a href="/login" className="text-gray-900 font-medium hover:underline">log in</a> to leave a comment.
          </p>
        </div>
      )}

      <div className="space-y-4">
        {comments.length === 0 ? (
          <p className="text-gray-500 text-center py-6">No comments yet. Be the first to comment!</p>
        ) : (
          comments.map((comment) => (
            <Comment
              key={comment._id}
              comment={comment}
              blogId={blogId}
              onUpdate={handleUpdate}
              onDelete={handleDelete}
            />
          ))
        )}
      </div>
    </div>
  );
}

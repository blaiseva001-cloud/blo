'use client';

import { useState } from 'react';
import { getUser } from '@/lib/auth';
import { blogAPI } from '@/lib/api';
import { Pencil, Trash2, Check, X } from 'lucide-react';

export default function Comment({ comment, blogId, onUpdate, onDelete }) {
  const [isEditing, setIsEditing] = useState(false);
  const [editText, setEditText] = useState(comment.text);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const currentUser = getUser();
  const canModify = currentUser && (
    currentUser._id === comment.user._id || currentUser.role === 'admin'
  );

  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
    });
  };

  const handleUpdate = async () => {
    if (!editText.trim()) return;
    setLoading(true);
    setError('');
    try {
      const token = localStorage.getItem('blog_token');
      await blogAPI.updateComment(token, blogId, comment._id, editText);
      onUpdate(comment._id, editText);
      setIsEditing(false);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const handleDelete = async () => {
    if (!confirm('Are you sure you want to delete this comment?')) return;
    setLoading(true);
    try {
      const token = localStorage.getItem('blog_token');
      await blogAPI.deleteComment(token, blogId, comment._id);
      onDelete(comment._id);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="bg-white p-4 rounded-lg border border-gray-200">
      <div className="flex justify-between items-start">
        <div className="flex-1">
          <div className="flex items-center mb-2">
            <span className="font-medium text-gray-900">{comment.user.username}</span>
            <span className="mx-2 text-gray-300">•</span>
            <span className="text-sm text-gray-500">{formatDate(comment.createdAt)}</span>
            {comment.user.role === 'admin' && (
              <span className="ml-2 px-2 py-0.5 bg-gray-900 text-white text-xs rounded-full">Admin</span>
            )}
          </div>
          {isEditing ? (
            <div className="mt-2">
              <textarea
                value={editText}
                onChange={(e) => setEditText(e.target.value)}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-gray-500 focus:border-transparent"
                rows="2"
                disabled={loading}
              />
              {error && <p className="text-sm text-red-600 mt-1">{error}</p>}
              <div className="flex space-x-2 mt-2">
                <button
                  onClick={handleUpdate}
                  disabled={loading}
                  className="px-3 py-1 bg-gray-900 text-white rounded-md hover:bg-gray-800 text-sm flex items-center"
                >
                  <Check size={14} className="mr-1" /> Save
                </button>
                <button
                  onClick={() => setIsEditing(false)}
                  className="px-3 py-1 border border-gray-300 text-gray-700 rounded-md hover:bg-gray-50 text-sm flex items-center"
                >
                  <X size={14} className="mr-1" /> Cancel
                </button>
              </div>
            </div>
          ) : (
            <p className="text-gray-700">{comment.text}</p>
          )}
        </div>
        {canModify && !isEditing && (
          <div className="flex space-x-2 ml-4">
            <button
              onClick={() => setIsEditing(true)}
              className="p-1 text-gray-500 hover:text-gray-700"
              title="Edit"
            >
              <Pencil size={16} />
            </button>
            <button
              onClick={handleDelete}
              className="p-1 text-gray-500 hover:text-red-600"
              title="Delete"
            >
              <Trash2 size={16} />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}

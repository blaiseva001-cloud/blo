#!/bin/bash


# Create app directory structure
mkdir -p app app/admin app/admin/blog app/admin/blog/create app/admin/blog/edit app/admin/blog/[id] app/admin/users app/admin/users/[id]
mkdir -p app/login app/register app/verify app/blogs app/blogs/[id]
mkdir -p components lib public

# ---- package.json ----


# ---- tailwind.config.js ----
cat > tailwind.config.js << 'EOF'
/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './pages/**/*.{js,ts,jsx,tsx,mdx}',
    './components/**/*.{js,ts,jsx,tsx,mdx}',
    './app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        gray: {
          50: '#f9fafb',
          100: '#f3f4f6',
          200: '#e5e7eb',
          300: '#d1d5db',
          400: '#9ca3af',
          500: '#6b7280',
          600: '#4b5563',
          700: '#374151',
          800: '#1f2937',
          900: '#111827',
          950: '#030712',
        },
      },
    },
  },
  plugins: [],
}
EOF

# ---- postcss.config.js ----
cat > postcss.config.js << 'EOF'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
}
EOF

# ---- next.config.js ----
cat > next.config.js << 'EOF'
/** @type {import('next').NextConfig} */
const nextConfig = {
  images: {
    remotePatterns: [
      {
        protocol: 'https',
        hostname: '**',
      },
    ],
  },
}

module.exports = nextConfig
EOF

# ---- .gitignore ----
cat > .gitignore << 'EOF'
# dependencies
/node_modules
/.pnp
.pnp.js
.yarn/install-state.gz

# testing
/coverage

# next.js
/.next/
/out/

# production
/build

# misc
.DS_Store
*.pem

# debug
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# local env files
.env*.local

# vercel
.vercel

# typescript
*.tsbuildinfo
next-env.d.ts
EOF

# ---- lib/api.js ----
cat > lib/api.js << 'EOF'
const API_BASE = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000/api';

async function request(endpoint, options = {}) {
  const headers = {
    'Content-Type': 'application/json',
    ...options.headers,
  };

  const config = {
    ...options,
    headers,
  };

  try {
    const response = await fetch(`${API_BASE}${endpoint}`, config);
    const data = await response.json();

    if (!response.ok) {
      throw new Error(data.message || 'Something went wrong');
    }

    return data;
  } catch (error) {
    console.error('API Error:', error);
    throw error;
  }
}

// Auth
export const authAPI = {
  register: (userData) => request('/auth/register', {
    method: 'POST',
    body: JSON.stringify(userData),
  }),
  verifyOTP: (data) => request('/auth/verify-otp', {
    method: 'POST',
    body: JSON.stringify(data),
  }),
  resendOTP: (email) => request('/auth/resend-otp', {
    method: 'POST',
    body: JSON.stringify({ email }),
  }),
  login: (credentials) => request('/auth/login', {
    method: 'POST',
    body: JSON.stringify(credentials),
  }),
};

// Users
export const userAPI = {
  getProfile: (token) => request('/users/profile', {
    headers: { Authorization: `Bearer ${token}` },
  }),
  updateProfile: (token, data) => request('/users/profile', {
    method: 'PUT',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(data),
  }),
  getAllUsers: (token) => request('/users', {
    headers: { Authorization: `Bearer ${token}` },
  }),
  getUserById: (token, id) => request(`/users/${id}`, {
    headers: { Authorization: `Bearer ${token}` },
  }),
  deleteUser: (token, id) => request(`/users/${id}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${token}` },
  }),
};

// Blogs
export const blogAPI = {
  getAll: () => request('/blogs'),
  getById: (id) => request(`/blogs/${id}`),
  create: (token, data) => request('/blogs', {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(data),
  }),
  update: (token, id, data) => request(`/blogs/${id}`, {
    method: 'PUT',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(data),
  }),
  delete: (token, id) => request(`/blogs/${id}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${token}` },
  }),
  addComment: (token, blogId, text) => request(`/blogs/${blogId}/comments`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify({ text }),
  }),
  updateComment: (token, blogId, commentId, text) => request(`/blogs/${blogId}/comments/${commentId}`, {
    method: 'PUT',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify({ text }),
  }),
  deleteComment: (token, blogId, commentId) => request(`/blogs/${blogId}/comments/${commentId}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${token}` },
  }),
};
EOF

# ---- lib/auth.js ----
cat > lib/auth.js << 'EOF'
const TOKEN_KEY = 'blog_token';
const USER_KEY = 'blog_user';

export const setAuthData = (token, user) => {
  if (typeof window !== 'undefined') {
    localStorage.setItem(TOKEN_KEY, token);
    localStorage.setItem(USER_KEY, JSON.stringify(user));
  }
};

export const getToken = () => {
  if (typeof window !== 'undefined') {
    return localStorage.getItem(TOKEN_KEY);
  }
  return null;
};

export const getUser = () => {
  if (typeof window !== 'undefined') {
    const userStr = localStorage.getItem(USER_KEY);
    return userStr ? JSON.parse(userStr) : null;
  }
  return null;
};

export const isAuthenticated = () => {
  return !!getToken();
};

export const isAdmin = () => {
  const user = getUser();
  return user?.role === 'admin';
};

export const logout = () => {
  if (typeof window !== 'undefined') {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
  }
  window.location.href = '/login';
};

export const withAuth = (Component, requiredRole) => {
  return function AuthenticatedComponent(props) {
    const [loading, setLoading] = React.useState(true);
    const router = useRouter();

    React.useEffect(() => {
      const token = getToken();
      if (!token) {
        router.push('/login');
        return;
      }
      if (requiredRole) {
        const user = getUser();
        if (requiredRole === 'admin' && user?.role !== 'admin') {
          router.push('/');
          return;
        }
      }
      setLoading(false);
    }, []);

    if (loading) {
      return (
        <div className="min-h-screen flex items-center justify-center bg-gray-50">
          <div className="text-gray-500">Loading...</div>
        </div>
      );
    }

    return <Component {...props} />;
  };
};
EOF

# ---- components/Navbar.jsx ----
cat > components/Navbar.jsx << 'EOF'
'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { Menu, X, LogOut, User, Settings, FileText } from 'lucide-react';
import { useState, useEffect } from 'react';
import { getUser, logout, isAuthenticated, isAdmin } from '@/lib/auth';

export default function Navbar() {
  const [isOpen, setIsOpen] = useState(false);
  const [user, setUser] = useState(null);
  const router = useRouter();

  useEffect(() => {
    setUser(getUser());
  }, []);

  const handleLogout = () => {
    logout();
    router.push('/login');
  };

  const navLinks = [
    { href: '/', label: 'Home' },
  ];

  if (isAuthenticated()) {
    navLinks.push({ href: '/profile', label: 'Profile' });
    if (isAdmin()) {
      navLinks.push({ href: '/admin', label: 'Admin' });
    }
  }

  return (
    <nav className="bg-white border-b border-gray-200">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex justify-between h-16">
          <div className="flex">
            <div className="flex-shrink-0 flex items-center">
              <Link href="/" className="text-xl font-semibold text-gray-900">
                Blog<span className="text-gray-500">App</span>
              </Link>
            </div>
            <div className="hidden sm:ml-6 sm:flex sm:space-x-8">
              {navLinks.map((link) => (
                <Link
                  key={link.href}
                  href={link.href}
                  className="inline-flex items-center px-1 pt-1 text-sm font-medium text-gray-700 hover:text-gray-900 hover:border-gray-300"
                >
                  {link.label}
                </Link>
              ))}
            </div>
          </div>
          <div className="hidden sm:ml-6 sm:flex sm:items-center sm:space-x-4">
            {user ? (
              <>
                <span className="text-sm text-gray-600">Hi, {user.username}</span>
                <button
                  onClick={handleLogout}
                  className="p-2 rounded-full text-gray-500 hover:text-gray-700 hover:bg-gray-100"
                >
                  <LogOut size={20} />
                </button>
              </>
            ) : (
              <>
                <Link
                  href="/login"
                  className="text-gray-700 hover:text-gray-900 px-3 py-2 rounded-md text-sm font-medium"
                >
                  Login
                </Link>
                <Link
                  href="/register"
                  className="bg-gray-900 text-white hover:bg-gray-800 px-3 py-2 rounded-md text-sm font-medium"
                >
                  Register
                </Link>
              </>
            )}
          </div>
          <div className="-mr-2 flex items-center sm:hidden">
            <button
              onClick={() => setIsOpen(!isOpen)}
              className="inline-flex items-center justify-center p-2 rounded-md text-gray-500 hover:text-gray-700 hover:bg-gray-100 focus:outline-none"
            >
              {isOpen ? <X size={24} /> : <Menu size={24} />}
            </button>
          </div>
        </div>
      </div>

      {/* Mobile menu */}
      {isOpen && (
        <div className="sm:hidden">
          <div className="pt-2 pb-3 space-y-1">
            {navLinks.map((link) => (
              <Link
                key={link.href}
                href={link.href}
                className="block pl-3 pr-4 py-2 text-base font-medium text-gray-700 hover:text-gray-900 hover:bg-gray-50"
                onClick={() => setIsOpen(false)}
              >
                {link.label}
              </Link>
            ))}
          </div>
          <div className="pt-4 pb-3 border-t border-gray-200">
            {user ? (
              <div className="space-y-1">
                <div className="px-4 py-2 text-sm text-gray-500">Signed in as {user.username}</div>
                <button
                  onClick={handleLogout}
                  className="block w-full text-left px-4 py-2 text-base font-medium text-gray-700 hover:text-gray-900 hover:bg-gray-50"
                >
                  Sign out
                </button>
              </div>
            ) : (
              <div className="space-y-1">
                <Link
                  href="/login"
                  className="block px-4 py-2 text-base font-medium text-gray-700 hover:text-gray-900 hover:bg-gray-50"
                >
                  Login
                </Link>
                <Link
                  href="/register"
                  className="block px-4 py-2 text-base font-medium text-gray-700 hover:text-gray-900 hover:bg-gray-50"
                >
                  Register
                </Link>
              </div>
            )}
          </div>
        </div>
      )}
    </nav>
  );
}
EOF

# ---- components/CardBlog.jsx ----
cat > components/CardBlog.jsx << 'EOF'
import Link from 'next/link';
import Image from 'next/image';
import { Calendar, User } from 'lucide-react';

export default function CardBlog({ blog }) {
  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
  };

  return (
    <article className="bg-white border border-gray-200 rounded-lg overflow-hidden hover:shadow-md transition-shadow duration-200">
      <Link href={`/blogs/${blog._id}`}>
        {blog.image ? (
          <div className="relative h-48 w-full bg-gray-100">
            <Image
              src={blog.image}
              alt={blog.title}
              fill
              className="object-cover"
            />
          </div>
        ) : (
          <div className="h-48 bg-gray-100 flex items-center justify-center">
            <span className="text-gray-400">No image</span>
          </div>
        )}
        <div className="p-5">
          <h2 className="text-xl font-semibold text-gray-900 mb-2 line-clamp-2 hover:text-gray-700">
            {blog.title}
          </h2>
          <p className="text-gray-600 mb-4 line-clamp-3">{blog.description}</p>
          <div className="flex items-center text-sm text-gray-500 space-x-4">
            <div className="flex items-center">
              <User size={14} className="mr-1" />
              <span>{blog.author?.username || 'Unknown'}</span>
            </div>
            <div className="flex items-center">
              <Calendar size={14} className="mr-1" />
              <span>{formatDate(blog.createdAt)}</span>
            </div>
          </div>
          {blog.comments?.length > 0 && (
            <div className="mt-3 text-sm text-gray-500">
              {blog.comments.length} comment{blog.comments.length !== 1 ? 's' : ''}
            </div>
          )}
        </div>
      </Link>
    </article>
  );
}
EOF

# ---- components/CardDetailBlog.jsx ----
cat > components/CardDetailBlog.jsx << 'EOF'
'use client';

import Image from 'next/image';
import { Calendar, User, MessageSquare } from 'lucide-react';
import CommentSection from './CommentSection';

export default function CardDetailBlog({ blog }) {
  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
  };

  return (
    <article className="bg-white rounded-lg border border-gray-200 overflow-hidden">
      {blog.image && (
        <div className="relative h-96 w-full bg-gray-100">
          <Image
            src={blog.image}
            alt={blog.title}
            fill
            className="object-cover"
            priority
          />
        </div>
      )}
      <div className="p-6 md:p-8">
        <h1 className="text-3xl md:text-4xl font-bold text-gray-900 mb-4">{blog.title}</h1>
        <div className="flex items-center text-gray-500 mb-6 space-x-6">
          <div className="flex items-center">
            <User size={16} className="mr-2" />
            <span className="text-sm">{blog.author?.username || 'Unknown'}</span>
          </div>
          <div className="flex items-center">
            <Calendar size={16} className="mr-2" />
            <span className="text-sm">{formatDate(blog.createdAt)}</span>
          </div>
          <div className="flex items-center">
            <MessageSquare size={16} className="mr-2" />
            <span className="text-sm">{blog.comments?.length || 0} comments</span>
          </div>
        </div>
        <div className="prose prose-gray max-w-none">
          <p className="text-gray-700 whitespace-pre-line leading-relaxed">{blog.description}</p>
        </div>
      </div>
      <div className="border-t border-gray-200 p-6 md:p-8 bg-gray-50">
        <CommentSection blogId={blog._id} initialComments={blog.comments} />
      </div>
    </article>
  );
}
EOF

# ---- components/CommentSection.jsx ----
cat > components/CommentSection.jsx << 'EOF'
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
EOF

# ---- components/Comment.jsx ----
cat > components/Comment.jsx << 'EOF'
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
EOF

# ---- app/layout.js ----
cat > app/layout.js << 'EOF'
import './globals.css';
import Navbar from '@/components/Navbar';

export const metadata = {
  title: 'Blog App',
  description: 'A modern blogging platform',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en">
      <body className="bg-gray-50 min-h-screen">
        <Navbar />
        <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          {children}
        </main>
      </body>
    </html>
  );
}
EOF

# ---- app/globals.css ----
cat > app/globals.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;
EOF

# ---- app/page.js ----
cat > app/page.js << 'EOF'
import { blogAPI } from '@/lib/api';
import CardBlog from '@/components/CardBlog';

export const dynamic = 'force-dynamic';

export default async function HomePage() {
  let blogs = [];
  let error = null;

  try {
    blogs = await blogAPI.getAll();
  } catch (err) {
    error = err.message;
  }

  return (
    <div>
      <div className="mb-8">
        <h1 className="text-3xl font-bold text-gray-900 mb-2">Latest Posts</h1>
        <p className="text-gray-600">Discover stories, thinking, and expertise from writers on any topic.</p>
      </div>

      {error ? (
        <div className="bg-red-50 border border-red-200 text-red-700 px-4 py-3 rounded-lg">
          Failed to load blogs: {error}
        </div>
      ) : blogs.length === 0 ? (
        <div className="text-center py-12">
          <p className="text-gray-500 text-lg">No blog posts yet.</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {blogs.map((blog) => (
            <CardBlog key={blog._id} blog={blog} />
          ))}
        </div>
      )}
    </div>
  );
}
EOF

# ---- app/blogs/[id]/page.js ----
cat > app/blogs/[id]/page.js << 'EOF'
import { blogAPI } from '@/lib/api';
import CardDetailBlog from '@/components/CardDetailBlog';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export const dynamic = 'force-dynamic';

export default async function BlogDetailPage({ params }) {
  let blog = null;
  let error = null;

  try {
    blog = await blogAPI.getById(params.id);
  } catch (err) {
    error = err.message;
  }

  if (error) {
    return (
      <div>
        <Link href="/" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
          <ArrowLeft size={18} className="mr-1" /> Back to home
        </Link>
        <div className="bg-red-50 border border-red-200 text-red-700 px-4 py-3 rounded-lg">
          Failed to load blog: {error}
        </div>
      </div>
    );
  }

  if (!blog) {
    return (
      <div>
        <Link href="/" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
          <ArrowLeft size={18} className="mr-1" /> Back to home
        </Link>
        <div className="text-center py-12">
          <p className="text-gray-500 text-lg">Blog post not found.</p>
        </div>
      </div>
    );
  }

  return (
    <div>
      <Link href="/" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
        <ArrowLeft size={18} className="mr-1" /> Back to home
      </Link>
      <CardDetailBlog blog={blog} />
    </div>
  );
}
EOF

# ---- app/login/page.js ----
cat > app/login/page.js << 'EOF'
'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { authAPI } from '@/lib/api';
import { setAuthData } from '@/lib/auth';
import { LogIn } from 'lucide-react';

export default function LoginPage() {
  const [formData, setFormData] = useState({ email: '', password: '' });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const router = useRouter();

  const handleChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');
    try {
      const data = await authAPI.login(formData);
      setAuthData(data.token, data.user);
      router.push('/');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="max-w-md mx-auto">
      <div className="bg-white py-8 px-6 shadow-sm border border-gray-200 rounded-lg">
        <h2 className="text-2xl font-bold text-gray-900 mb-6 text-center">Sign In</h2>
        {error && (
          <div className="mb-4 p-3 bg-red-50 border border-red-200 text-red-700 rounded-md text-sm">
            {error}
          </div>
        )}
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-gray-700 mb-1">
              Email
            </label>
            <input
              type="email"
              id="email"
              name="email"
              value={formData.email}
              onChange={handleChange}
              required
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <div>
            <label htmlFor="password" className="block text-sm font-medium text-gray-700 mb-1">
              Password
            </label>
            <input
              type="password"
              id="password"
              name="password"
              value={formData.password}
              onChange={handleChange}
              required
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <button
            type="submit"
            disabled={loading}
            className="w-full py-2 px-4 bg-gray-900 text-white rounded-md hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-gray-500 focus:ring-offset-2 disabled:opacity-50 flex items-center justify-center"
          >
            <LogIn size={18} className="mr-2" />
            {loading ? 'Signing in...' : 'Sign In'}
          </button>
        </form>
        <p className="mt-4 text-center text-sm text-gray-600">
          Don't have an account?{' '}
          <Link href="/register" className="text-gray-900 font-medium hover:underline">
            Register
          </Link>
        </p>
      </div>
    </div>
  );
}
EOF

# ---- app/register/page.js ----
cat > app/register/page.js << 'EOF'
'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { authAPI } from '@/lib/api';
import { UserPlus } from 'lucide-react';

export default function RegisterPage() {
  const [formData, setFormData] = useState({ username: '', email: '', password: '' });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const router = useRouter();

  const handleChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');
    setSuccess('');
    try {
      const data = await authAPI.register(formData);
      setSuccess(data.message);
      // Store email for verification step
      sessionStorage.setItem('verifyEmail', formData.email);
      router.push('/verify');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="max-w-md mx-auto">
      <div className="bg-white py-8 px-6 shadow-sm border border-gray-200 rounded-lg">
        <h2 className="text-2xl font-bold text-gray-900 mb-6 text-center">Create Account</h2>
        {error && (
          <div className="mb-4 p-3 bg-red-50 border border-red-200 text-red-700 rounded-md text-sm">
            {error}
          </div>
        )}
        {success && (
          <div className="mb-4 p-3 bg-green-50 border border-green-200 text-green-700 rounded-md text-sm">
            {success}
          </div>
        )}
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="username" className="block text-sm font-medium text-gray-700 mb-1">
              Username
            </label>
            <input
              type="text"
              id="username"
              name="username"
              value={formData.username}
              onChange={handleChange}
              required
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-gray-700 mb-1">
              Email
            </label>
            <input
              type="email"
              id="email"
              name="email"
              value={formData.email}
              onChange={handleChange}
              required
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <div>
            <label htmlFor="password" className="block text-sm font-medium text-gray-700 mb-1">
              Password
            </label>
            <input
              type="password"
              id="password"
              name="password"
              value={formData.password}
              onChange={handleChange}
              required
              minLength="6"
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <button
            type="submit"
            disabled={loading}
            className="w-full py-2 px-4 bg-gray-900 text-white rounded-md hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-gray-500 focus:ring-offset-2 disabled:opacity-50 flex items-center justify-center"
          >
            <UserPlus size={18} className="mr-2" />
            {loading ? 'Creating account...' : 'Register'}
          </button>
        </form>
        <p className="mt-4 text-center text-sm text-gray-600">
          Already have an account?{' '}
          <Link href="/login" className="text-gray-900 font-medium hover:underline">
            Sign In
          </Link>
        </p>
      </div>
    </div>
  );
}
EOF

# ---- app/verify/page.js ----
cat > app/verify/page.js << 'EOF'
'use client';

import { useState, useEffect } from 'react';
import { useRouter } from 'next/navigation';
import { authAPI } from '@/lib/api';
import { setAuthData } from '@/lib/auth';
import { Shield, RefreshCw } from 'lucide-react';

export default function VerifyPage() {
  const [email, setEmail] = useState('');
  const [otp, setOtp] = useState('');
  const [loading, setLoading] = useState(false);
  const [resendLoading, setResendLoading] = useState(false);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [cooldown, setCooldown] = useState(0);
  const router = useRouter();

  useEffect(() => {
    const storedEmail = sessionStorage.getItem('verifyEmail');
    if (!storedEmail) {
      router.push('/register');
    } else {
      setEmail(storedEmail);
    }
  }, []);

  useEffect(() => {
    if (cooldown > 0) {
      const timer = setTimeout(() => setCooldown(cooldown - 1), 1000);
      return () => clearTimeout(timer);
    }
  }, [cooldown]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');
    try {
      const data = await authAPI.verifyOTP({ email, otp });
      setAuthData(data.token, data.user);
      sessionStorage.removeItem('verifyEmail');
      router.push('/');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const handleResend = async () => {
    setResendLoading(true);
    setError('');
    setSuccess('');
    try {
      await authAPI.resendOTP(email);
      setSuccess('New OTP sent to your email.');
      setCooldown(60); // 60 seconds cooldown
    } catch (err) {
      setError(err.message);
    } finally {
      setResendLoading(false);
    }
  };

  return (
    <div className="max-w-md mx-auto">
      <div className="bg-white py-8 px-6 shadow-sm border border-gray-200 rounded-lg">
        <div className="text-center mb-6">
          <div className="inline-flex items-center justify-center w-12 h-12 bg-gray-100 rounded-full mb-4">
            <Shield className="text-gray-700" size={24} />
          </div>
          <h2 className="text-2xl font-bold text-gray-900">Verify Email</h2>
          <p className="text-gray-600 mt-2">
            We sent a verification code to <span className="font-medium">{email}</span>
          </p>
        </div>
        {error && (
          <div className="mb-4 p-3 bg-red-50 border border-red-200 text-red-700 rounded-md text-sm">
            {error}
          </div>
        )}
        {success && (
          <div className="mb-4 p-3 bg-green-50 border border-green-200 text-green-700 rounded-md text-sm">
            {success}
          </div>
        )}
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="otp" className="block text-sm font-medium text-gray-700 mb-1">
              OTP Code
            </label>
            <input
              type="text"
              id="otp"
              value={otp}
              onChange={(e) => setOtp(e.target.value)}
              placeholder="Enter 6-digit code"
              required
              pattern="[0-9]{6}"
              maxLength="6"
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent text-center text-2xl tracking-widest"
            />
          </div>
          <button
            type="submit"
            disabled={loading}
            className="w-full py-2 px-4 bg-gray-900 text-white rounded-md hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-gray-500 focus:ring-offset-2 disabled:opacity-50"
          >
            {loading ? 'Verifying...' : 'Verify Account'}
          </button>
        </form>
        <div className="mt-4 text-center">
          <p className="text-sm text-gray-600 mb-2">Didn't receive the code?</p>
          <button
            onClick={handleResend}
            disabled={resendLoading || cooldown > 0}
            className="inline-flex items-center text-sm text-gray-900 font-medium hover:underline disabled:text-gray-400 disabled:no-underline"
          >
            <RefreshCw size={14} className={`mr-1 ${resendLoading ? 'animate-spin' : ''}`} />
            {cooldown > 0 ? `Resend in ${cooldown}s` : 'Resend OTP'}
          </button>
        </div>
      </div>
    </div>
  );
}
EOF

# ---- app/admin/layout.js ----
cat > app/admin/layout.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { getUser, isAdmin, logout } from '@/lib/auth';
import { LayoutDashboard, Users, FileText, LogOut, PlusCircle, List } from 'lucide-react';

export default function AdminLayout({ children }) {
  const [loading, setLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    const user = getUser();
    if (!user) {
      router.push('/login');
    } else if (!isAdmin()) {
      router.push('/');
    } else {
      setLoading(false);
    }
  }, []);

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="text-gray-500">Loading...</div>
      </div>
    );
  }

  const navItems = [
    { href: '/admin', label: 'Dashboard', icon: LayoutDashboard },
    { href: '/admin/users', label: 'Users', icon: Users },
    { href: '/admin/blog', label: 'Blog Posts', icon: FileText },
    { href: '/admin/blog/create', label: 'New Post', icon: PlusCircle },
  ];

  return (
    <div className="flex h-[calc(100vh-4rem)]">
      {/* Sidebar */}
      <aside className="w-64 bg-white border-r border-gray-200">
        <nav className="p-4 space-y-2">
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <Link
                key={item.href}
                href={item.href}
                className="flex items-center px-4 py-2 text-gray-700 rounded-lg hover:bg-gray-100"
              >
                <Icon size={18} className="mr-3" />
                {item.label}
              </Link>
            );
          })}
          <button
            onClick={() => logout()}
            className="w-full flex items-center px-4 py-2 text-red-600 rounded-lg hover:bg-red-50"
          >
            <LogOut size={18} className="mr-3" />
            Logout
          </button>
        </nav>
      </aside>
      {/* Main content */}
      <main className="flex-1 overflow-y-auto p-6 bg-gray-50">
        {children}
      </main>
    </div>
  );
}
EOF

# ---- app/admin/page.js ----
cat > app/admin/page.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import { userAPI, blogAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { Users, FileText, TrendingUp } from 'lucide-react';

export default function AdminDashboard() {
  const [stats, setStats] = useState({ users: 0, blogs: 0, comments: 0 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    const fetchStats = async () => {
      try {
        const token = getToken();
        const [users, blogs] = await Promise.all([
          userAPI.getAllUsers(token),
          blogAPI.getAll(),
        ]);
        const totalComments = blogs.reduce((sum, blog) => sum + (blog.comments?.length || 0), 0);
        setStats({
          users: users.length,
          blogs: blogs.length,
          comments: totalComments,
        });
      } catch (err) {
        setError(err.message);
      } finally {
        setLoading(false);
      }
    };
    fetchStats();
  }, []);

  const cards = [
    { title: 'Total Users', value: stats.users, icon: Users, color: 'bg-gray-100 text-gray-700' },
    { title: 'Total Posts', value: stats.blogs, icon: FileText, color: 'bg-gray-100 text-gray-700' },
    { title: 'Total Comments', value: stats.comments, icon: TrendingUp, color: 'bg-gray-100 text-gray-700' },
  ];

  if (loading) {
    return <div className="text-gray-500">Loading dashboard...</div>;
  }

  if (error) {
    return <div className="text-red-600">Error: {error}</div>;
  }

  return (
    <div>
      <h1 className="text-2xl font-bold text-gray-900 mb-6">Dashboard</h1>
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        {cards.map((card, idx) => {
          const Icon = card.icon;
          return (
            <div key={idx} className="bg-white p-6 rounded-lg border border-gray-200 shadow-sm">
              <div className="flex items-center">
                <div className={`p-3 rounded-full ${card.color} mr-4`}>
                  <Icon size={24} />
                </div>
                <div>
                  <p className="text-sm text-gray-500">{card.title}</p>
                  <p className="text-3xl font-semibold text-gray-900">{card.value}</p>
                </div>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
EOF

# ---- app/admin/users/page.js ----
cat > app/admin/users/page.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { userAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { Trash2, Eye, Shield } from 'lucide-react';

export default function AdminUsersPage() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const token = getToken();

  const fetchUsers = async () => {
    try {
      const data = await userAPI.getAllUsers(token);
      setUsers(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchUsers();
  }, []);

  const handleDelete = async (id, username) => {
    if (!confirm(`Are you sure you want to delete user "${username}"?`)) return;
    try {
      await userAPI.deleteUser(token, id);
      setUsers(users.filter(u => u._id !== id));
    } catch (err) {
      alert(err.message);
    }
  };

  if (loading) return <div className="text-gray-500">Loading users...</div>;
  if (error) return <div className="text-red-600">Error: {error}</div>;

  return (
    <div>
      <h1 className="text-2xl font-bold text-gray-900 mb-6">Manage Users</h1>
      <div className="bg-white border border-gray-200 rounded-lg overflow-hidden">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Username</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Email</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Role</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Verified</th>
              <th className="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
            </tr>
          </thead>
          <tbody className="bg-white divide-y divide-gray-200">
            {users.map((user) => (
              <tr key={user._id}>
                <td className="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">{user.username}</td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{user.email}</td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  {user.role === 'admin' ? (
                    <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-gray-900 text-white">
                      <Shield size={12} className="mr-1" /> Admin
                    </span>
                  ) : 'User'}
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  {user.otpVerify ? '✅' : '❌'}
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                  <Link href={`/admin/users/${user._id}`} className="text-gray-600 hover:text-gray-900 mr-3">
                    <Eye size={18} />
                  </Link>
                  <button
                    onClick={() => handleDelete(user._id, user.username)}
                    className="text-red-600 hover:text-red-800"
                  >
                    <Trash2 size={18} />
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
EOF

# ---- app/admin/users/[id]/page.js ----
cat > app/admin/users/[id]/page.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { userAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { ArrowLeft, Save } from 'lucide-react';

export default function AdminUserDetailPage({ params }) {
  const [user, setUser] = useState(null);
  const [formData, setFormData] = useState({ username: '', email: '', role: 'user' });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const router = useRouter();
  const token = getToken();

  useEffect(() => {
    const fetchUser = async () => {
      try {
        const data = await userAPI.getUserById(token, params.id);
        setUser(data);
        setFormData({ username: data.username, email: data.email, role: data.role });
      } catch (err) {
        setError(err.message);
      } finally {
        setLoading(false);
      }
    };
    fetchUser();
  }, [params.id]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSaving(true);
    try {
      // Use updateProfile which works for admin updating others (same endpoint)
      await userAPI.updateProfile(token, { ...formData });
      router.push('/admin/users');
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <div className="text-gray-500">Loading user...</div>;
  if (error) return <div className="text-red-600">Error: {error}</div>;
  if (!user) return <div className="text-gray-500">User not found</div>;

  return (
    <div>
      <Link href="/admin/users" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
        <ArrowLeft size={18} className="mr-1" /> Back to users
      </Link>
      <div className="bg-white p-6 rounded-lg border border-gray-200">
        <h1 className="text-xl font-semibold text-gray-900 mb-6">Edit User: {user.username}</h1>
        <form onSubmit={handleSubmit} className="space-y-4 max-w-lg">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Username</label>
            <input
              type="text"
              value={formData.username}
              onChange={(e) => setFormData({ ...formData, username: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Email</label>
            <input
              type="email"
              value={formData.email}
              onChange={(e) => setFormData({ ...formData, email: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Role</label>
            <select
              value={formData.role}
              onChange={(e) => setFormData({ ...formData, role: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            >
              <option value="user">User</option>
              <option value="admin">Admin</option>
            </select>
          </div>
          <button
            type="submit"
            disabled={saving}
            className="inline-flex items-center px-4 py-2 bg-gray-900 text-white rounded-md hover:bg-gray-800 disabled:opacity-50"
          >
            <Save size={18} className="mr-2" />
            {saving ? 'Saving...' : 'Save Changes'}
          </button>
        </form>
      </div>
    </div>
  );
}
EOF

# ---- app/admin/blog/page.js ----
cat > app/admin/blog/page.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { blogAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { Pencil, Trash2, Eye, Plus } from 'lucide-react';

export default function AdminBlogListPage() {
  const [blogs, setBlogs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const token = getToken();

  const fetchBlogs = async () => {
    try {
      const data = await blogAPI.getAll();
      setBlogs(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchBlogs();
  }, []);

  const handleDelete = async (id, title) => {
    if (!confirm(`Are you sure you want to delete "${title}"?`)) return;
    try {
      await blogAPI.delete(token, id);
      setBlogs(blogs.filter(b => b._id !== id));
    } catch (err) {
      alert(err.message);
    }
  };

  if (loading) return <div className="text-gray-500">Loading blogs...</div>;
  if (error) return <div className="text-red-600">Error: {error}</div>;

  return (
    <div>
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Manage Blog Posts</h1>
        <Link
          href="/admin/blog/create"
          className="inline-flex items-center px-4 py-2 bg-gray-900 text-white rounded-md hover:bg-gray-800"
        >
          <Plus size={18} className="mr-2" /> New Post
        </Link>
      </div>
      <div className="bg-white border border-gray-200 rounded-lg overflow-hidden">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Title</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Author</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Comments</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Date</th>
              <th className="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
            </tr>
          </thead>
          <tbody className="bg-white divide-y divide-gray-200">
            {blogs.map((blog) => (
              <tr key={blog._id}>
                <td className="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">{blog.title}</td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{blog.author?.username}</td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{blog.comments?.length || 0}</td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  {new Date(blog.createdAt).toLocaleDateString()}
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                  <Link href={`/blogs/${blog._id}`} className="text-gray-600 hover:text-gray-900 mr-3" target="_blank">
                    <Eye size={18} />
                  </Link>
                  <Link href={`/admin/blog/edit/${blog._id}`} className="text-gray-600 hover:text-gray-900 mr-3">
                    <Pencil size={18} />
                  </Link>
                  <button
                    onClick={() => handleDelete(blog._id, blog.title)}
                    className="text-red-600 hover:text-red-800"
                  >
                    <Trash2 size={18} />
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
EOF

# ---- app/admin/blog/create/page.js ----
cat > app/admin/blog/create/page.js << 'EOF'
'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { blogAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { ArrowLeft, Save } from 'lucide-react';

export default function AdminBlogCreatePage() {
  const [formData, setFormData] = useState({ title: '', description: '', image: '' });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const router = useRouter();

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');
    try {
      const token = getToken();
      await blogAPI.create(token, formData);
      router.push('/admin/blog');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div>
      <Link href="/admin/blog" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
        <ArrowLeft size={18} className="mr-1" /> Back to posts
      </Link>
      <div className="bg-white p-6 rounded-lg border border-gray-200">
        <h1 className="text-xl font-semibold text-gray-900 mb-6">Create New Post</h1>
        {error && <div className="mb-4 p-3 bg-red-50 text-red-700 rounded-md">{error}</div>}
        <form onSubmit={handleSubmit} className="space-y-4 max-w-3xl">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Title</label>
            <input
              type="text"
              value={formData.title}
              onChange={(e) => setFormData({ ...formData, title: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Image URL (optional)</label>
            <input
              type="text"
              value={formData.image}
              onChange={(e) => setFormData({ ...formData, image: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              placeholder="https://example.com/image.jpg"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Description</label>
            <textarea
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              rows="8"
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <button
            type="submit"
            disabled={loading}
            className="inline-flex items-center px-4 py-2 bg-gray-900 text-white rounded-md hover:bg-gray-800 disabled:opacity-50"
          >
            <Save size={18} className="mr-2" />
            {loading ? 'Creating...' : 'Publish Post'}
          </button>
        </form>
      </div>
    </div>
  );
}
EOF

# ---- app/admin/blog/edit/[id]/page.js ----
cat > app/admin/blog/edit/[id]/page.js << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { blogAPI } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { ArrowLeft, Save } from 'lucide-react';

export default function AdminBlogEditPage({ params }) {
  const [formData, setFormData] = useState({ title: '', description: '', image: '' });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const router = useRouter();
  const token = getToken();

  useEffect(() => {
    const fetchBlog = async () => {
      try {
        const data = await blogAPI.getById(params.id);
        setFormData({ title: data.title, description: data.description, image: data.image || '' });
      } catch (err) {
        setError(err.message);
      } finally {
        setLoading(false);
      }
    };
    fetchBlog();
  }, [params.id]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSaving(true);
    setError('');
    try {
      await blogAPI.update(token, params.id, formData);
      router.push('/admin/blog');
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <div className="text-gray-500">Loading blog...</div>;
  if (error && !formData.title) return <div className="text-red-600">Error: {error}</div>;

  return (
    <div>
      <Link href="/admin/blog" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
        <ArrowLeft size={18} className="mr-1" /> Back to posts
      </Link>
      <div className="bg-white p-6 rounded-lg border border-gray-200">
        <h1 className="text-xl font-semibold text-gray-900 mb-6">Edit Post</h1>
        {error && <div className="mb-4 p-3 bg-red-50 text-red-700 rounded-md">{error}</div>}
        <form onSubmit={handleSubmit} className="space-y-4 max-w-3xl">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Title</label>
            <input
              type="text"
              value={formData.title}
              onChange={(e) => setFormData({ ...formData, title: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Image URL (optional)</label>
            <input
              type="text"
              value={formData.image}
              onChange={(e) => setFormData({ ...formData, image: e.target.value })}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Description</label>
            <textarea
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              rows="8"
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-gray-500 focus:border-transparent"
              required
            />
          </div>
          <button
            type="submit"
            disabled={saving}
            className="inline-flex items-center px-4 py-2 bg-gray-900 text-white rounded-md hover:bg-gray-800 disabled:opacity-50"
          >
            <Save size={18} className="mr-2" />
            {saving ? 'Saving...' : 'Update Post'}
          </button>
        </form>
      </div>
    </div>
  );
}
EOF

# Create a simple public directory with favicon placeholder
mkdir -p public
cat > public/favicon.ico << 'EOF'
EOF

echo "✅ Frontend structure created successfully!"
echo "👉 Next steps:"
echo "   cd frontend"
echo "   npm install"
echo "   npm run dev"
echo ""
echo "Make sure the backend is running on port 5000."
echo "Set NEXT_PUBLIC_API_URL in .env.local if backend runs elsewhere."
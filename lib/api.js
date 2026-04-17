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
  getUserById: (token, id) => {
    if (!id || id === 'undefined') {
      throw new Error('User ID is required');
    }
    return request(`/users/${id}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
  },
  deleteUser: (token, id) => {
    if (!id || id === 'undefined') {
      throw new Error('User ID is required');
    }
    return request(`/users/${id}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${token}` },
    });
  },
};

// Blogs
export const blogAPI = {
  getAll: () => request('/blogs'),

  getById: (id) => {
    if (!id || id === 'undefined') {
      throw new Error('Blog ID is required');
    }
    return request(`/blogs/${id}`);
  },

  create: (token, data) => request('/blogs', {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(data),
  }),

  update: (token, id, data) => {
    if (!id || id === 'undefined') {
      throw new Error('Blog ID is required');
    }
    return request(`/blogs/${id}`, {
      method: 'PUT',
      headers: { Authorization: `Bearer ${token}` },
      body: JSON.stringify(data),
    });
  },

  delete: (token, id) => {
    if (!id || id === 'undefined') {
      throw new Error('Blog ID is required');
    }
    return request(`/blogs/${id}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${token}` },
    });
  },

  addComment: (token, blogId, text) => {
    if (!blogId || blogId === 'undefined') {
      throw new Error('Blog ID is required');
    }
    return request(`/blogs/${blogId}/comments`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: JSON.stringify({ text }),
    });
  },

  updateComment: (token, blogId, commentId, text) => {
    if (!blogId || blogId === 'undefined') {
      throw new Error('Blog ID is required');
    }
    if (!commentId || commentId === 'undefined') {
      throw new Error('Comment ID is required');
    }
    return request(`/blogs/${blogId}/comments/${commentId}`, {
      method: 'PUT',
      headers: { Authorization: `Bearer ${token}` },
      body: JSON.stringify({ text }),
    });
  },

  deleteComment: (token, blogId, commentId) => {
    if (!blogId || blogId === 'undefined') {
      throw new Error('Blog ID is required');
    }
    if (!commentId || commentId === 'undefined') {
      throw new Error('Comment ID is required');
    }
    return request(`/blogs/${blogId}/comments/${commentId}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${token}` },
    });
  },
};
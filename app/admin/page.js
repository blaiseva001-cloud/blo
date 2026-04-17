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

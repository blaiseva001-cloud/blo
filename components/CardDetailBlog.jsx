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

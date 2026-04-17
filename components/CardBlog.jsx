import Link from 'next/link';
import Image from 'next/image';
import { Calendar, User } from 'lucide-react';

export default function CardBlog({ blog }) {
  // Guard clause for missing blog data
  if (!blog) return null;

  const formatDate = (dateString) => {
    if (!dateString) return 'Unknown date';
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
  };

  const content = (
    <article className="bg-white border border-gray-200 rounded-lg overflow-hidden hover:shadow-md transition-shadow duration-200">
      {blog.image ? (
        <div className="relative h-48 w-full bg-gray-100">
          <Image
            src={blog.image}
            alt={blog.title || 'Blog post image'}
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
          {blog.title || 'Untitled'}
        </h2>
        <p className="text-gray-600 mb-4 line-clamp-3">{blog.description || ''}</p>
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
    </article>
  );

  // Only wrap in Link if _id is valid
  const isValidId = blog._id && blog._id !== 'undefined';
  return isValidId ? <Link href={`/blogs/${blog._id}`}>{content}</Link> : content;
}
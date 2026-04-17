import { blogAPI } from '@/lib/api';
import CardDetailBlog from '@/components/CardDetailBlog';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export const dynamic = 'force-dynamic';

export default async function BlogDetailPage({ params }) {
  // In Next.js 15+, params might be a Promise; await it just in case
  const resolvedParams = await params;
  const id = resolvedParams?.id;

  // Log for debugging (visible in terminal)
  console.log('BlogDetailPage received id:', id, typeof id);

  // Handle undefined or invalid ID from routing
  if (!id || id === 'undefined' || id === 'null' || id === '') {
    return (
      <div>
        <Link href="/" className="inline-flex items-center text-gray-600 hover:text-gray-900 mb-6">
          <ArrowLeft size={18} className="mr-1" /> Back to home
        </Link>
        <div className="bg-yellow-50 border border-yellow-200 text-yellow-800 px-4 py-3 rounded-lg">
          Invalid blog ID provided. (Received: {JSON.stringify(id)})
        </div>
      </div>
    );
  }

  let blog = null;
  let error = null;

  try {
    blog = await blogAPI.getById(id);
  } catch (err) {
    error = err.message;
    console.error('Error fetching blog:', err);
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
import { blogAPI } from '@/lib/api';
import CardBlog from '@/components/CardBlog';

export const dynamic = 'force-dynamic';

export default async function HomePage() {
  let blogs = [];
  let error = null;

  try {
    const fetchedBlogs = await blogAPI.getAll();
    // Filter out any blogs that don't have a valid _id
    blogs = fetchedBlogs.filter(blog => blog && blog._id && blog._id !== 'undefined');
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
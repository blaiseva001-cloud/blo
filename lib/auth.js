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

import { useState, useEffect } from 'react';
import { Home, MapPin } from 'lucide-react';

interface Campus {
  id: number;
  name: string;
}

interface SidebarProps {
  isOpen: boolean;
}

// サンプルデータ
const sampleCampuses: Campus[] = [
  { id: 1, name: '東京キャンパス' },
  { id: 2, name: '大阪キャンパス' },
  { id: 3, name: '名古屋キャンパス' },
  { id: 4, name: '福岡キャンパス' },
  { id: 5, name: '札幌キャンパス' },
];

export default function Sidebar({ isOpen }: SidebarProps) {
  const [campuses, setCampuses] = useState<Campus[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetchCampuses();
  }, []);

  const fetchCampuses = async () => {
    try {
      // サンプルデータを返す（実際のAPIコールをシミュレート）
      await new Promise(resolve => setTimeout(resolve, 500)); // ローディングをシミュレート
      setCampuses(sampleCampuses);
    } catch (error) {
      console.error('Error fetching campuses:', error);
    } finally {
      setLoading(false);
    }
  };

  return (
    <aside
      className={`fixed left-0 top-0 h-screen bg-white border-r border-gray-200 transition-all duration-300 ease-in-out z-40 ${
        isOpen ? 'w-64' : 'w-16'
      }`}
    >
      <div className="flex flex-col h-full">
        <div className="flex-1 overflow-y-auto py-6">
          <nav className="space-y-1 px-3">
            <a
              href="#"
              className="flex items-center px-3 py-3 text-gray-700 rounded-lg hover:bg-blue-50 hover:text-blue-600 transition-colors duration-200 group"
            >
              <Home className="w-5 h-5 flex-shrink-0 text-gray-500 group-hover:text-blue-600" />
              <span
                className={`ml-3 text-sm font-medium transition-all duration-300 ${
                  isOpen ? 'opacity-100 translate-x-0' : 'opacity-0 -translate-x-4 absolute'
                }`}
              >
                Dashboard
              </span>
            </a>

            {isOpen && (
              <div className="pt-4 pb-2 px-3">
                <h3 className="text-xs font-semibold text-gray-400 uppercase tracking-wider">
                  Campuses
                </h3>
              </div>
            )}

            {loading ? (
              <div className="px-3 py-3">
                <div className="animate-pulse flex items-center">
                  <div className="w-5 h-5 bg-gray-200 rounded"></div>
                  {isOpen && <div className="ml-3 h-4 bg-gray-200 rounded w-24"></div>}
                </div>
              </div>
            ) : (
              campuses.map((campus) => (
                <a
                  key={campus.id}
                  href="#"
                  className="flex items-center px-3 py-3 text-gray-700 rounded-lg hover:bg-blue-50 hover:text-blue-600 transition-colors duration-200 group"
                >
                  <MapPin className="w-5 h-5 flex-shrink-0 text-gray-500 group-hover:text-blue-600" />
                  <span
                    className={`ml-3 text-sm font-medium transition-all duration-300 ${
                      isOpen ? 'opacity-100 translate-x-0' : 'opacity-0 -translate-x-4 absolute'
                    }`}
                  >
                    {campus.name}
                  </span>
                </a>
              ))
            )}
          </nav>
        </div>

        <div className="border-t border-gray-200 p-4">
          <div className="flex items-center">
            <div className="w-8 h-8 rounded-full bg-gradient-to-br from-blue-500 to-blue-600 flex items-center justify-center flex-shrink-0">
              <span className="text-white text-sm font-semibold">N</span>
            </div>
            <div
              className={`ml-3 transition-all duration-300 ${
                isOpen ? 'opacity-100 translate-x-0' : 'opacity-0 -translate-x-4 absolute'
              }`}
            >
              <p className="text-sm font-medium text-gray-900">Naoki</p>
              <p className="text-xs text-gray-500">Online</p>
            </div>
          </div>
        </div>
      </div>
    </aside>
  );
}

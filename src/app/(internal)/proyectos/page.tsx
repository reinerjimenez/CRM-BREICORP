import { ServicesWorkspace } from '@/modules/services/workspace';

export default function ProjectsPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  return <ServicesWorkspace type="digital_project" searchParams={searchParams}/>;
}
